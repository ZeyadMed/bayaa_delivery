import 'package:flutter/material.dart';

import '../../../../../core/local/session_manager.dart';
import '../../../../../core/service_locator/service_locator.dart';
import '../../../../shared/services/location_tracker.dart';
import '../../../../shared/widgets/driver_colors.dart';

/// "بنبعت موقعك" while tracking, or a warning with a fix button when the
/// location is off or not allowed although it should be sent.
class LocationStatusBar extends StatelessWidget {
  const LocationStatusBar({
    super.key,
    required this.shouldTrack,
    required this.onRetry,
  });

  final bool shouldTrack;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tracker = getIt<DriverLocationTracker>();
    return ListenableBuilder(
      listenable: Listenable.merge([tracker.isTracking, tracker.access]),
      builder: (context, _) {
        if (!shouldTrack) return const SizedBox.shrink();
        final freelance = SessionManager.isFreelance;
        if (tracker.isTracking.value) {
          return _Bar(
            icon: Icons.my_location,
            text: freelance
                ? 'بنبعت موقعك كل 30 ثانية عشان توصلك الطلبات القريبة'
                : 'بنبعت موقعك للعميل كل 30 ثانية',
            color: DriverColors.available,
            background: DriverColors.availableSoft,
          );
        }
        final access = tracker.access.value;
        if (access == null) return const SizedBox.shrink();
        final (String text, String action) = switch (access) {
          LocationAccess.serviceDisabled => (
            freelance
                ? 'الـ GPS مقفول، مش هتوصلك طلبات'
                : 'الـ GPS مقفول، العميل مش هيشوف مكانك',
            'افتح الـ GPS',
          ),
          LocationAccess.deniedForever => (
            'التطبيق ممنوع من الموقع، اسمح بيه من الإعدادات',
            'الإعدادات',
          ),
          _ => (
            freelance
                ? 'محتاجين إذن الموقع عشان توصلك الطلبات القريبة'
                : 'محتاجين إذن الموقع عشان العميل يتابعك',
            'اسمح',
          ),
        };
        return _Bar(
          icon: Icons.location_off_outlined,
          text: text,
          color: DriverColors.warning,
          background: DriverColors.warningSoft,
          actionLabel: action,
          onAction: () async {
            if (access == LocationAccess.denied) {
              onRetry();
            } else {
              await tracker.openSettings();
            }
          },
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.icon,
    required this.text,
    required this.color,
    required this.background,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color background;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: color,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}
