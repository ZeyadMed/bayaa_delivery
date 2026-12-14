import 'package:flutter/material.dart';

import '../../../../shared/models/order_model.dart';
import '../../../../shared/widgets/driver_colors.dart';

/// The single main action, by status: "استلمت الطلب" (once the store marks
/// it ReadyForPickup) then "تم التوصيل".
class OrderActionBar extends StatelessWidget {
  const OrderActionBar({
    super.key,
    required this.order,
    required this.isUpdating,
    required this.onPressed,
    this.onRelease,
  });

  final OrderModel order;
  final bool isUpdating;
  final VoidCallback onPressed;

  /// Freelance: "اعتذر عن الطلب", shown only before pickup.
  final VoidCallback? onRelease;

  @override
  Widget build(BuildContext context) {
    final (
      String? label,
      String hint,
      IconData icon,
      Color color,
    ) = switch (order) {
      _ when order.canPickUp => (
        'استلمت الطلب',
        'دوس بعد ما تستلم الطلب من الفرع',
        Icons.shopping_bag_outlined,
        DriverColors.primary,
      ),
      _ when order.canDeliver => (
        'تم التوصيل',
        order.isCash
            ? 'اتأكد إنك حصّلت الفلوس من العميل'
            : 'مدفوع - متحصّلش حاجة، سلّمه للعميل بس',
        Icons.task_alt,
        DriverColors.available,
      ),
      _ when order.status == OrderStatus.delivered => (
        null,
        'الطلب اتسلّم للعميل',
        Icons.check_circle,
        DriverColors.available,
      ),
      _ when order.isWaitingForStore => (
        null,
        'المحل بيجهّز الطلب، هيوصلك إشعار أول ما يبقى جاهز للاستلام',
        Icons.soup_kitchen_outlined,
        DriverColors.warning,
      ),
      _ when order.status == OrderStatus.pending => (
        null,
        'المحل لسه ماقبلش الطلب، استنى لما يتقبل',
        Icons.hourglass_empty,
        DriverColors.warning,
      ),
      _ => (
        null,
        'مفيش حاجة مطلوبة منك في الطلب ده (${order.statusLabel})',
        Icons.info_outline,
        DriverColors.muted,
      ),
    };

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            color: Colors.black12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: label == null ? 0 : 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (label == null) ...[
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: label == null ? color : DriverColors.muted,
                      fontWeight: label == null
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (label != null)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: isUpdating ? null : onPressed,
              icon: isUpdating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Icon(icon),
              label: Text(
                label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          if (onRelease != null && order.canRelease)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: DriverColors.danger,
                ),
                onPressed: isUpdating ? null : onRelease,
                icon: const Icon(Icons.undo, size: 18),
                label: const Text(
                  'اعتذر عن الطلب',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
