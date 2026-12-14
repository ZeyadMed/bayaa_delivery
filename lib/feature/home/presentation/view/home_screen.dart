import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/local/session_manager.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../core/utils/image.dart';
import '../../../freelance/presentation/logic/available_orders_cubit.dart';
import '../../../freelance/presentation/view/freelance_orders_sliver.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/services/location_tracker.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/order_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../logic/active_orders_cubit.dart';
import '../logic/home_cubit.dart';
import 'widget/availability_card.dart';
import 'widget/location_status_bar.dart';
import 'widget/stats_grid.dart';

/// Availability switch + stats + active orders. The cubits are provided by
/// the shell, which also handles polling and location tracking.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(BuildContext context) async {
    await Future.wait([
      context.read<HomeCubit>().load(),
      context.read<ActiveOrdersCubit>().load(silent: true),
      if (SessionManager.isFreelance)
        context.read<AvailableOrdersCubit>().load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriverColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: BlocBuilder<HomeCubit, HomeState>(
                    builder: (context, state) => _Header(driver: state.driver),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: BlocBuilder<HomeCubit, HomeState>(
                    builder: (context, home) {
                      final orders = context.watch<ActiveOrdersCubit>().state;
                      // The list is fresher than stats once it has loaded.
                      final activeOrders = orders.status == LoadStatus.success
                          ? orders.orders.length
                          : home.activeOrders;
                      final carrying = activeOrders > 0;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AvailabilityCard(
                            isAvailable: home.isAvailable,
                            isLoading: home.isTogglingAvailability,
                            activeOrders: activeOrders,
                            onChanged: (value) => context
                                .read<HomeCubit>()
                                .setAvailability(value),
                          ),
                          LocationStatusBar(
                            shouldTrack: home.isAvailable || carrying,
                            onRetry: () => getIt<DriverLocationTracker>()
                                .setShouldTrack(true, context: context),
                          ),
                          const SizedBox(height: 14),
                          StatsGrid(
                            stats: home.stats,
                            activeOrders: activeOrders,
                            showEarnings: SessionManager.isFreelance,
                            onWalletTap: SessionManager.isFreelance
                                ? () => context.push(Routes.freelanceWallet)
                                : null,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (SessionManager.isFreelance)
                const FreelanceOrdersSliver()
              else ...const [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 22, 16, 10),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'طلباتك الحالية',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                ActiveOrdersSliver(),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.driver});

  final DriverModel? driver;

  @override
  Widget build(BuildContext context) {
    final d = driver;
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: DriverColors.primary,
          backgroundImage: d?.imageUrl != null
              ? CachedNetworkImageProvider(d!.imageUrl!)
              : null,
          child: d?.imageUrl == null
              ? Text(
                  d?.initial ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                d == null ? 'أهلاً بيك' : 'أهلاً يا ${d.firstName}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (SessionManager.isFreelance || d?.vendorName != null)
                Text(
                  SessionManager.isFreelance
                      ? 'دليفري حر'
                      : 'شغال مع ${d!.vendorName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: DriverColors.muted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Image.asset(
          Images.deliveryLogo,
          height: 40,
          semanticLabel: 'بيّاع دليفري',
        ),
      ],
    );
  }
}

/// Orders with the driver now. Public: the freelance "طلباتي" tab uses it.
class ActiveOrdersSliver extends StatelessWidget {
  const ActiveOrdersSliver({super.key, this.emptySubtitle});

  /// Replaces the store-driver hint of the empty state.
  final String? emptySubtitle;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveOrdersCubit, ActiveOrdersState>(
      builder: (context, state) {
        if (state.status == LoadStatus.initial ||
            (state.status == LoadStatus.loading && state.orders.isEmpty)) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (state.status == LoadStatus.failure && state.orders.isEmpty) {
          return SliverToBoxAdapter(
            child: MessageView.error(
              message: state.errorMessage ?? 'مش قادرين نجيب الطلبات',
              onRetry: () => context.read<ActiveOrdersCubit>().load(),
            ),
          );
        }
        if (state.orders.isEmpty) {
          final available = context.select(
            (HomeCubit c) => c.state.isAvailable,
          );
          return SliverToBoxAdapter(
            child: MessageView(
              icon: Icons.inventory_2_outlined,
              title: 'مفيش طلبات معاك دلوقتي',
              subtitle: emptySubtitle != null
                  ? emptySubtitle!
                  : available
                  ? 'أول ما المحل يبعتلك طلب هيظهر هنا'
                  : 'شغّل "متاح للشغل" عشان المحل يقدر يبعتلك طلبات',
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
              return OrderCard(
                order: order,
                onTap: () =>
                    context.push(Routes.orderDetails(order.id), extra: order),
              );
            },
          ),
        );
      },
    );
  }
}
