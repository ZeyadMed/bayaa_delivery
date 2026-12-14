import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../shared/services/external_launcher.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/driver_colors.dart';
import '../../../models/available_order_model.dart';

/// An open order: store, pickup and delivery distances, the delivery fee,
/// the cash to collect, and a big "قبول" button.
class AvailableOrderCard extends StatelessWidget {
  const AvailableOrderCard({
    super.key,
    required this.order,
    required this.isAccepting,
    required this.onAccept,
  });

  final AvailableOrderModel order;
  final bool isAccepting;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final logo = order.storeLogoUrl;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DriverColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DriverColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: DriverColors.background,
                backgroundImage: logo != null
                    ? CachedNetworkImageProvider(logo)
                    : null,
                child: logo == null
                    ? const Icon(Icons.storefront, color: DriverColors.cash)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.storeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [
                        '#${order.id}',
                        if (order.branchName != null) order.branchName!,
                        if (order.itemsCount > 0) '${order.itemsCount} صنف',
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: DriverColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (order.hasBranchLocation)
                IconButton(
                  tooltip: 'الفرع على الخريطة',
                  onPressed: () => ExternalLauncher.navigateTo(
                    order.branchLatitude!,
                    order.branchLongitude!,
                  ),
                  icon: const Icon(
                    Icons.map_outlined,
                    color: DriverColors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Distance(
                  icon: Icons.storefront_outlined,
                  label: 'الاستلام على بعد',
                  value: order.pickupDistanceKm,
                  color: Colors.blue.shade700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Distance(
                  icon: Icons.location_on_outlined,
                  label: 'التوصيل',
                  value: order.distanceKm,
                  color: DriverColors.available,
                ),
              ),
            ],
          ),
          if (order.shortAddress.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.near_me_outlined,
                  size: 16,
                  color: DriverColors.muted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.shortAddress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 22, color: DriverColors.border),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'التوصيل',
                    style: TextStyle(fontSize: 12, color: DriverColors.muted),
                  ),
                  Text(
                    formatMoney(order.deliveryFee),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: DriverColors.available,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _PaymentPill(order: order),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: DriverColors.available,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: isAccepting ? null : onAccept,
            icon: isAccepting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline),
            label: const Text(
              'قبول',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _Distance extends StatelessWidget {
  const _Distance({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final double? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: DriverColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: DriverColors.muted,
                  ),
                ),
                Text(
                  value == null ? '-' : formatKm(value),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "حصّل X جنيه" when there is cash to collect (`cashToCollect`),
/// "مدفوع - متحصّلش حاجة" otherwise.
class _PaymentPill extends StatelessWidget {
  const _PaymentPill({required this.order});

  final AvailableOrderModel order;

  @override
  Widget build(BuildContext context) {
    final cash = order.isCash;
    final color = cash ? DriverColors.cash : DriverColors.paid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cash ? DriverColors.cashSoft : DriverColors.paidSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            cash ? Icons.payments_outlined : Icons.check_circle_outline,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            cash
                ? 'حصّل ${order.cashToCollect.toStringAsFixed(2)} جنيه'
                : 'مدفوع - متحصّلش حاجة',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
