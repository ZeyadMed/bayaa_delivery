import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../utils/formatters.dart';
import 'driver_colors.dart';

/// "حصّل 258.50 ج.م" when there is cash to collect (`cashToCollect`),
/// "مدفوع" otherwise.
class PaymentBadge extends StatelessWidget {
  const PaymentBadge({super.key, required this.order, this.large = false});

  final OrderModel order;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final cash = order.isCash;
    final text = cash ? 'حصّل ${formatMoney(order.amountToCollect)}' : 'مدفوع';
    return _Pill(
      text: text,
      icon: cash ? Icons.payments_outlined : Icons.check_circle_outline,
      color: cash ? DriverColors.cash : DriverColors.paid,
      background: cash ? DriverColors.cashSoft : DriverColors.paidSoft,
      large: large,
    );
  }
}

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final (Color color, Color bg) = switch (order.status) {
      OrderStatus.pending ||
      OrderStatus.accepted ||
      OrderStatus.preparing => (DriverColors.warning, DriverColors.warningSoft),
      OrderStatus.readyForPickup => (Colors.teal.shade700, Colors.teal.shade50),
      OrderStatus.outForDelivery => (Colors.blue.shade700, Colors.blue.shade50),
      OrderStatus.delivered => (
        DriverColors.available,
        DriverColors.availableSoft,
      ),
      OrderStatus.cancelled ||
      OrderStatus.rejected => (DriverColors.danger, Colors.red.shade50),
      _ => (DriverColors.muted, DriverColors.border),
    };
    return _Pill(text: order.statusLabel, color: color, background: bg);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.color,
    required this.background,
    this.icon,
    this.large = false,
  });

  final String text;
  final Color color;
  final Color background;
  final IconData? icon;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 10,
        vertical: large ? 8 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: large ? 18 : 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: large ? 15 : 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
