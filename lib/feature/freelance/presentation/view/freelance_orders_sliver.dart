import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/service_locator/service_locator.dart';
import '../../../home/presentation/logic/active_orders_cubit.dart';
import '../../../home/presentation/logic/home_cubit.dart';
import '../../../home/presentation/view/home_screen.dart';
import '../../../shared/services/driver_events.dart';
import '../../../shared/services/location_tracker.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../logic/available_orders_cubit.dart';
import 'widget/available_order_card.dart';

/// Freelance home, under the stats: the "طلبات متاحة" / "طلباتي" tabs.
/// Opens "طلبات متاحة" on a tapped FreelanceOrderAvailable push.
class FreelanceOrdersSliver extends StatefulWidget {
  const FreelanceOrdersSliver({super.key});

  @override
  State<FreelanceOrdersSliver> createState() => _FreelanceOrdersSliverState();
}

class _FreelanceOrdersSliverState extends State<FreelanceOrdersSliver> {
  /// 0: طلبات متاحة, 1: طلباتي.
  int _tab = 0;
  late final StreamSubscription<DriverEvent> _eventsSub;

  @override
  void initState() {
    super.initState();
    // Carrying orders already: start on them.
    if (context.read<ActiveOrdersCubit>().state.orders.isNotEmpty) _tab = 1;
    _eventsSub = DriverEvents.stream.listen((event) {
      if (event is ShowAvailableOrders && mounted) setState(() => _tab = 0);
    });
  }

  @override
  void dispose() {
    _eventsSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final available = context.select(
      (AvailableOrdersCubit c) =>
          c.state.status == AvailableOrdersStatus.success
          ? c.state.orders.length
          : null,
    );
    final mine = context.select(
      (ActiveOrdersCubit c) =>
          c.state.status == LoadStatus.success ? c.state.orders.length : null,
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          sliver: SliverToBoxAdapter(
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: DriverColors.primary,
                selectedForegroundColor: Colors.white,
                backgroundColor: Colors.white,
                side: const BorderSide(color: DriverColors.border),
                textStyle: const TextStyle(
                  fontFamily: 'Alexandria',
                  fontWeight: FontWeight.w700,
                ),
              ),
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.local_offer_outlined),
                  label: Text(
                    available == null
                        ? 'طلبات متاحة'
                        : 'طلبات متاحة ($available)',
                  ),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.delivery_dining_outlined),
                  label: Text(mine == null ? 'طلباتي' : 'طلباتي ($mine)'),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
        ),
        if (_tab == 0)
          const _AvailableOrdersList()
        else
          const ActiveOrdersSliver(
            emptySubtitle: 'اقبل طلب من "طلبات متاحة" وهيظهر هنا',
          ),
      ],
    );
  }
}

class _AvailableOrdersList extends StatelessWidget {
  const _AvailableOrdersList();

  Future<void> _fixLocation(BuildContext context) async {
    final tracker = getIt<DriverLocationTracker>();
    final cubit = context.read<AvailableOrdersCubit>();
    final access = tracker.access.value;
    if (access == LocationAccess.serviceDisabled ||
        access == LocationAccess.deniedForever) {
      await tracker.openSettings();
      return;
    }
    await tracker.setShouldTrack(true, context: context);
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AvailableOrdersCubit, AvailableOrdersState>(
      builder: (context, state) {
        final cubit = context.read<AvailableOrdersCubit>();
        Widget box(Widget child) => SliverToBoxAdapter(child: child);
        switch (state.status) {
          case AvailableOrdersStatus.initial || AvailableOrdersStatus.loading
              when state.orders.isEmpty:
            return box(
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          case AvailableOrdersStatus.notAvailable:
            final toggling = context.select(
              (HomeCubit c) => c.state.isTogglingAvailability,
            );
            return box(
              MessageView(
                icon: Icons.power_settings_new,
                title: 'خلّي نفسك متاح عشان تشوف الطلبات',
                subtitle: 'أول ما تبقى متاح هتشوف طلبات المحلات القريبة منك',
                actionLabel: toggling ? null : 'خلّيني متاح',
                onAction: () => context.read<HomeCubit>().setAvailability(true),
              ),
            );
          case AvailableOrdersStatus.needsLocation:
            return box(
              MessageView(
                icon: Icons.location_off_outlined,
                title: 'محتاجين موقعك',
                subtitle: 'شغّل الـ GPS واسمح للتطبيق بالموقع عشان نجيبلك الطلبات القريبة منك',
                actionLabel: 'شغّل الموقع',
                onAction: () => _fixLocation(context),
              ),
            );
          case AvailableOrdersStatus.failure when state.orders.isEmpty:
            return box(
              MessageView.error(
                message: state.errorMessage ?? 'مش قادرين نجيب الطلبات',
                onRetry: cubit.load,
              ),
            );
          default:
            break;
        }
        if (state.orders.isEmpty) {
          return box(
            const MessageView(
              icon: Icons.radar,
              title: 'مفيش طلبات قريبة منك دلوقتي',
              subtitle: 'خلّيك متاح، هيوصلك إشعار أول ما يظهر طلب في منطقتك',
            ),
          );
        }
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: state.orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final order = state.orders[index];
              return AvailableOrderCard(
                key: ValueKey(order.id),
                order: order,
                isAccepting: state.accepting.contains(order.id),
                onAccept: () => cubit.accept(order.id),
              );
            },
          ),
        );
      },
    );
  }
}
