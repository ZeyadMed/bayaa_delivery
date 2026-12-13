import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/local/session_manager.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../core/widgets/tabs_back_handler.dart';
import '../../../../extensions/context_extension.dart';
import '../../../freelance/data/freelance_api.dart';
import '../../../freelance/presentation/logic/available_orders_cubit.dart';
import '../../../history/presentation/logic/history_cubit.dart';
import '../../../history/presentation/view/history_screen.dart';
import '../../../home/presentation/logic/active_orders_cubit.dart';
import '../../../home/presentation/logic/home_cubit.dart';
import '../../../home/presentation/view/home_screen.dart';
import '../../../profile/presentation/view/profile_screen.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/services/driver_push_handler.dart';
import '../../../shared/services/location_tracker.dart';
import '../../../shared/widgets/driver_colors.dart';

/// Logged-in area: الرئيسية / السجل / حسابي.
///
/// Owns the cubits shared by the tabs, polls the active orders every 20s
/// (and, for a freelance driver, the available orders every 15s) while the
/// app is in the foreground, and starts/stops location tracking (available
/// **or** carrying orders).
class DriverShell extends StatelessWidget {
  const DriverShell({super.key});

  @override
  Widget build(BuildContext context) {
    final api = getIt<DriverApi>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => HomeCubit(api)..load()),
        BlocProvider(
          create: (_) => ActiveOrdersCubit(api)
            ..load()
            ..startPolling(),
        ),
        BlocProvider(create: (_) => HistoryCubit(api)),
        if (SessionManager.isFreelance)
          BlocProvider(
            create: (_) => AvailableOrdersCubit(
              getIt<FreelanceApi>(),
              getIt<DriverLocationTracker>(),
            )..startPolling(),
          ),
      ],
      child: const _ShellView(),
    );
  }
}

class _ShellView extends StatefulWidget {
  const _ShellView();

  @override
  State<_ShellView> createState() => _ShellViewState();
}

class _ShellViewState extends State<_ShellView> {
  int _index = 0;
  late final AppLifecycleListener _lifecycle;
  final _tracker = getIt<DriverLocationTracker>();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume, onPause: _onPause);
    DriverPushHandler.registerDeviceToken();
  }

  void _onResume() {
    final orders = context.read<ActiveOrdersCubit>();
    orders
      ..load(silent: true)
      ..startPolling();
    context.read<HomeCubit>().refreshStats();
    if (SessionManager.isFreelance) {
      context.read<AvailableOrdersCubit>()
        ..load(silent: true)
        ..startPolling();
    }
  }

  /// Location keeps going in the background; list polling doesn't.
  void _onPause() {
    context.read<ActiveOrdersCubit>().stopPolling();
    if (SessionManager.isFreelance) {
      context.read<AvailableOrdersCubit>().stopPolling();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool _shouldTrack() {
    final home = context.read<HomeCubit>().state;
    final orders = context.read<ActiveOrdersCubit>().state;
    final carrying = orders.status == LoadStatus.success
        ? orders.orders.isNotEmpty
        : home.activeOrders > 0;
    return home.isAvailable || carrying;
  }

  void _syncTracking() {
    // Wait for the first answers before deciding.
    final home = context.read<HomeCubit>().state;
    final orders = context.read<ActiveOrdersCubit>().state;
    if (home.driver == null && home.stats == null) return;
    if (orders.status == LoadStatus.initial ||
        orders.status == LoadStatus.loading) {
      return;
    }
    _tracker.setShouldTrack(_shouldTrack(), context: context);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<HomeCubit, HomeState>(
          listenWhen: (p, c) =>
              p.isAvailable != c.isAvailable ||
              p.activeOrders != c.activeOrders ||
              (p.driver == null && c.driver != null),
          listener: (_, _) => _syncTracking(),
        ),
        BlocListener<ActiveOrdersCubit, ActiveOrdersState>(
          listenWhen: (p, c) =>
              p.status != c.status || p.orders.isEmpty != c.orders.isEmpty,
          listener: (_, _) => _syncTracking(),
        ),
        if (SessionManager.isFreelance) ...[
          // Available orders are requested only while "متاح للشغل" is on.
          BlocListener<HomeCubit, HomeState>(
            listenWhen: (p, c) =>
                p.isAvailable != c.isAvailable ||
                (p.driver == null && p.stats == null) !=
                    (c.driver == null && c.stats == null),
            listener: (context, home) {
              if (home.driver == null && home.stats == null) return;
              context.read<AvailableOrdersCubit>().setAvailable(
                home.isAvailable,
              );
            },
          ),
          BlocListener<AvailableOrdersCubit, AvailableOrdersState>(
            listenWhen: (p, c) => p.noticeTick != c.noticeTick,
            listener: (context, state) {
              if (state.notice != null) context.showErrorMessage(state.notice!);
            },
          ),
          BlocListener<AvailableOrdersCubit, AvailableOrdersState>(
            listenWhen: (p, c) => p.acceptedTick != c.acceptedTick,
            listener: (context, state) {
              final order = state.accepted;
              if (order == null) return;
              context.showSuccessMessage('الطلب #${order.id} بقى معاك');
              context.push(Routes.orderDetails(order.id), extra: order);
            },
          ),
        ],
        BlocListener<HomeCubit, HomeState>(
          listenWhen: (p, c) => p.messageTick != c.messageTick,
          listener: (context, state) {
            if (state.message != null) {
              context.showSuccessMessage(state.message!);
            }
          },
        ),
        BlocListener<ActiveOrdersCubit, ActiveOrdersState>(
          listenWhen: (p, c) => p.noticeTick != c.noticeTick,
          listener: (context, state) {
            final notice = state.notice;
            if (notice == null) return;
            state.noticeIsWarning
                ? context.showErrorMessage(notice)
                : context.showSuccessMessage(
                    notice,
                    icon: Icons.notifications_active,
                  );
          },
        ),
      ],
      child: TabsBackHandler(
        isOnFirstTab: _index == 0,
        goToFirstTab: () => setState(() => _index = 0),
        child: Scaffold(
          body: IndexedStack(
            index: _index,
            children: [
              const HomeScreen(),
              // Built on first open, so history loads only when needed.
              _index == 1 || _visited.contains(1)
                  ? const HistoryScreen()
                  : const SizedBox.shrink(),
              const ProfileScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            backgroundColor: Colors.white,
            indicatorColor: DriverColors.availableSoft,
            onDestinationSelected: (i) => setState(() {
              _visited.add(i);
              _index = i;
            }),
            destinations: [
              NavigationDestination(
                icon: BlocBuilder<ActiveOrdersCubit, ActiveOrdersState>(
                  buildWhen: (p, c) => p.orders.length != c.orders.length,
                  builder: (context, state) => Badge(
                    isLabelVisible: state.orders.isNotEmpty,
                    label: Text('${state.orders.length}'),
                    child: const Icon(Icons.home_outlined),
                  ),
                ),
                selectedIcon: const Icon(Icons.home),
                label: 'الرئيسية',
              ),
              const NavigationDestination(
                icon: Icon(Icons.history),
                label: 'السجل',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'حسابي',
              ),
            ],
          ),
        ),
      ),
    );
  }

  final Set<int> _visited = {0};
}
