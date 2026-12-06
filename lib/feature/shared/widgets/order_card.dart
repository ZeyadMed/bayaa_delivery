import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../utils/formatters.dart';
import 'driver_colors.dart';
import 'order_badges.dart';

/// Order in a list: number, store and branch, customer area, distance, total
/// and the payment badge.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.showDeliveredAt = false,
  });

  final OrderModel order;
  final VoidCallback onTap;

  /// History: show when it was delivered instead of the status.
  final bool showDeliveredAt;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DriverColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: DriverColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'طلب #${order.id}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (showDeliveredAt)
                    Text(
                      formatDateTime(order.deliveredAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: DriverColors.muted,
                      ),
                    )
                  else
                    OrderStatusChip(order: order),
                ],
              ),
              const SizedBox(height: 10),
              _Line(
                icon: Icons.storefront_outlined,
                text: [
                  order.storeName,
                  if (order.branchName != null) order.branchName!,
                ].join(' • '),
              ),
              const SizedBox(height: 6),
              _Line(
                icon: Icons.location_on_outlined,
                text: order.shortAddress.isEmpty ? '-' : order.shortAddress,
                trailing: order.distanceKm != null
                    ? formatKm(order.distanceKm)
                    : null,
              ),
              const Divider(height: 22, color: DriverColors.border),
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'الإجمالي',
                        style: TextStyle(
                          fontSize: 12,
                          color: DriverColors.muted,
                        ),
                      ),
                      Text(
                        formatMoney(order.total),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  PaymentBadge(order: order),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text, this.trailing});

  final IconData icon;
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: DriverColors.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 12,
              color: DriverColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
