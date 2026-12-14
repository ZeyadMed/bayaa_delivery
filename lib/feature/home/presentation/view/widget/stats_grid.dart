import 'package:flutter/material.dart';

import '../../../../shared/models/driver_stats_model.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/driver_colors.dart';

/// Active orders, delivered today, cash to collect, cash collected today
/// (cash part of the orders only). Freelance: also today's earnings and the
/// wallet balance.
class StatsGrid extends StatelessWidget {
  const StatsGrid({
    super.key,
    required this.stats,
    required this.activeOrders,
    this.showEarnings = false,
    this.onWalletTap,
  });

  final DriverStatsModel? stats;
  final int activeOrders;

  /// Freelance: earnings + balance row.
  final bool showEarnings;
  final VoidCallback? onWalletTap;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    String v(String Function(DriverStatsModel) f) => s == null ? '-' : f(s);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.delivery_dining,
                label: 'طلبات معاك',
                value: s == null ? '-' : '$activeOrders',
                color: Colors.blue.shade700,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                icon: Icons.task_alt,
                label: 'وصّلت النهارده',
                value: v((s) => '${s.todayDelivered}'),
                color: DriverColors.available,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.payments_outlined,
                label: 'فلوس هتحصّلها',
                hint: 'طلبات كاش معاك',
                value: v((s) => formatMoney(s.cashToCollect)),
                color: DriverColors.cash,
                highlight: (s?.cashToCollect ?? 0) > 0,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                icon: Icons.account_balance_wallet_outlined,
                label: 'حصّلت النهارده',
                value: v((s) => formatMoney(s.todayCashCollected)),
                color: DriverColors.paid,
              ),
            ),
          ],
        ),
        if (showEarnings) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.trending_up,
                  label: 'ربحك النهارده',
                  hint: s == null
                      ? null
                      : 'الشهر ده ${formatMoney(s.monthEarnings)}',
                  value: v((s) => formatMoney(s.todayEarnings)),
                  color: DriverColors.available,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: onWalletTap,
                  child: _StatTile(
                    icon: Icons.account_balance_outlined,
                    label: 'رصيدك',
                    hint: s == null
                        ? null
                        : s.balance < 0
                        ? 'عليك للمنصة'
                        : s.balance > 0
                        ? 'ليك عند المنصة'
                        : 'متقفل',
                    value: v((s) => formatMoney(s.balance.abs())),
                    color: (s?.balance ?? 0) < 0
                        ? DriverColors.danger
                        : DriverColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.hint,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? hint;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? DriverColors.cashSoft : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? DriverColors.cash : DriverColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: DriverColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          if (hint != null)
            Text(
              hint!,
              style: const TextStyle(fontSize: 10.5, color: DriverColors.muted),
            ),
        ],
      ),
    );
  }
}
