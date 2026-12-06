import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/routes.dart';
import '../../../home/presentation/logic/home_cubit.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/order_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../logic/history_cubit.dart';

/// Delivered orders + delivery counts. [HistoryCubit] is provided by the
/// shell and loaded the first time this tab opens.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    final cubit = context.read<HistoryCubit>();
    if (cubit.state.isInitial) cubit.refresh();
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      context.read<HistoryCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriverColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'الطلبات اللي وصّلتها',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<HomeCubit>().refreshStats();
          await context.read<HistoryCubit>().refresh();
        },
        child: BlocBuilder<HistoryCubit, HistoryState>(
          builder: (context, state) {
            return CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
                  sliver: SliverToBoxAdapter(child: _CountsRow()),
                ),
                if (state.orders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: state.isLoading || state.isInitial
                          ? const CircularProgressIndicator()
                          : state.errorMessage != null
                          ? MessageView.error(
                              message: state.errorMessage!,
                              onRetry: context.read<HistoryCubit>().refresh,
                            )
                          : const MessageView(
                              icon: Icons.history,
                              title: 'لسه ماوصّلتش طلبات',
                              subtitle: 'الطلبات اللي هتسلّمها هتظهر هنا',
                            ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList.separated(
                      itemCount: state.orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final order = state.orders[index];
                        return OrderCard(
                          order: order,
                          showDeliveredAt: true,
                          onTap: () => context.push(
                            Routes.orderDetails(order.id),
                            extra: order,
                          ),
                        );
                      },
                    ),
                  ),
                if (state.isLoadingMore)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CountsRow extends StatelessWidget {
  const _CountsRow();

  @override
  Widget build(BuildContext context) {
    final stats = context.select((HomeCubit c) => c.state.stats);
    Widget tile(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: DriverColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: DriverColors.muted),
            ),
          ],
        ),
      ),
    );
    String n(int? v) => v == null ? '-' : '$v';
    return Column(
      children: [
        Row(
          children: [
            tile('النهارده', n(stats?.todayDelivered)),
            const SizedBox(width: 8),
            tile('الشهر ده', n(stats?.monthDelivered)),
            const SizedBox(width: 8),
            tile('من الأول', n(stats?.totalDelivered)),
          ],
        ),
        if (stats != null && stats.todayCashCollected > 0) ...[
          const SizedBox(height: 8),
          Text(
            'حصّلت النهارده ${formatMoney(stats.todayCashCollected)}',
            style: const TextStyle(fontSize: 12.5, color: DriverColors.muted),
          ),
        ],
      ],
    );
  }
}
