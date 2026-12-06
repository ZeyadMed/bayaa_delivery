import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../shared/models/order_model.dart';
import '../../../../shared/widgets/driver_colors.dart';

/// Pickup (branch) and drop-off (customer) pins, OpenStreetMap tiles.
class OrderMap extends StatelessWidget {
  const OrderMap({super.key, required this.order});

  final OrderModel order;

  static const Color pickupColor = DriverColors.cash;
  static const Color dropOffColor = DriverColors.primary;

  @override
  Widget build(BuildContext context) {
    final pickup = order.hasBranchLocation
        ? LatLng(order.branchLatitude!, order.branchLongitude!)
        : null;
    final dropOff = order.hasDeliveryLocation
        ? LatLng(order.deliveryLatitude!, order.deliveryLongitude!)
        : null;
    final points = [?pickup, ?dropOff];
    if (points.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 220,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: points.first,
                initialZoom: 14,
                initialCameraFit: points.length > 1
                    ? CameraFit.coordinates(
                        coordinates: points,
                        padding: const EdgeInsets.all(48),
                        maxZoom: 16,
                      )
                    : null,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.theone.bayaa_delivery',
                ),
                if (pickup != null && dropOff != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [pickup, dropOff],
                        strokeWidth: 3,
                        color: DriverColors.primary.withValues(alpha: .6),
                        pattern: StrokePattern.dashed(segments: const [8, 6]),
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (pickup != null)
                      _pin(pickup, Icons.storefront, pickupColor),
                    if (dropOff != null)
                      _pin(dropOff, Icons.home, dropOffColor),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap contributors',
                  alignment: Alignment.bottomLeft,
                ),
              ],
            ),
            const PositionedDirectional(
              top: 8,
              start: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Legend(color: pickupColor, label: 'الاستلام'),
                  SizedBox(height: 4),
                  _Legend(color: dropOffColor, label: 'التسليم'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Marker _pin(LatLng point, IconData icon, Color color) => Marker(
    point: point,
    width: 40,
    height: 48,
    alignment: Alignment.topCenter,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        Container(width: 3, height: 10, color: color),
      ],
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 5, backgroundColor: color),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}
