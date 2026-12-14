import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/service_locator/service_locator.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../../data/freelance_api.dart';
import '../../models/wallet_model.dart';
import '../logic/wallet_cubit.dart';

/// Freelance "المحفظة": what the driver owes the platform (negative balance)
/// or is owed (positive), and every movement.
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => WalletCubit(getIt<FreelanceApi>())..refresh(),
      child: const _WalletView(),
    );
  }
}

class _WalletView extends StatefulWidget {
  const _WalletView();

  @override
  State<_WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<_WalletView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final p = _scrollController.position;
      if (p.pixels >= p.maxScrollExtent - 300) {
        context.read<WalletCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WalletCubit>();
    return Scaffold(
      backgroundColor: DriverColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'المحفظة',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: cubit.refresh,
        child: BlocBuilder<WalletCubit, WalletState>(
          builder: (context, state) {
            if (state.balance == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 120),
                  Center(
                    child: state.errorMessage != null
                        ? MessageView.error(
                            message: state.errorMessage!,
                            onRetry: cubit.refresh,
                          )
                        : const CircularProgressIndicator(),
                  ),
                ],
              );
            }
            return CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: _BalanceCard(balance: state.balance!),
                  ),
                ),
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'الحركات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (state.transactions.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: MessageView(
                        icon: Icons.receipt_long_outlined,
                        title: 'مفيش حركات لسه',
                        subtitle:
                            'أرباح التوصيل والكاش اللي بتحصّله هيظهروا هنا',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList.separated(
                      itemCount: state.transactions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) =>
                          _TransactionTile(tx: state.transactions[i]),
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

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final double balance;

  @override
  Widget build(BuildContext context) {
    final owes = balance < 0;
    final color = owes
        ? DriverColors.danger
        : balance > 0
        ? DriverColors.available
        : DriverColors.muted;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .4)),
      ),
      child: Column(
        children: [
          const Text(
            'رصيدك',
            style: TextStyle(fontSize: 13, color: DriverColors.muted),
          ),
          const SizedBox(height: 6),
          Text(
            formatMoney(balance),
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            walletBalanceLabel(balance),
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx});

  final WalletTransactionModel tx;

  IconData get _icon => switch (tx.type) {
    WalletTransactionType.deliveryEarning => Icons.delivery_dining,
    WalletTransactionType.cashCollected => Icons.payments_outlined,
    WalletTransactionType.cashReceived => Icons.call_made,
    WalletTransactionType.payout => Icons.account_balance_outlined,
    WalletTransactionType.adjustment ||
    WalletTransactionType.unknown => Icons.tune,
  };

  @override
  Widget build(BuildContext context) {
    final positive = tx.amount >= 0;
    final color = positive ? DriverColors.available : DriverColors.danger;
    final subtitle = [
      if (tx.orderId != null) 'طلب #${tx.orderId}',
      if (tx.createdAt != null) formatDateTime(tx.createdAt),
    ].join(' • ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DriverColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withValues(alpha: .1),
            child: Icon(_icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: DriverColors.muted,
                    ),
                  ),
                if (tx.note != null)
                  Text(
                    tx.note!,
                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${positive ? '+' : '−'}${formatMoney(tx.amount.abs())}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontWeight: FontWeight.w800, color: color),
              ),
              Text(
                'الرصيد ${formatMoney(tx.balanceAfter)}',
                style: const TextStyle(fontSize: 11, color: DriverColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
