import 'package:flutter/material.dart';

import '../../../../../core/local/session_manager.dart';
import '../../../../shared/widgets/driver_colors.dart';

/// The big "متاح للشغل" switch (green when on).
class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({
    super.key,
    required this.isAvailable,
    required this.isLoading,
    required this.activeOrders,
    required this.onChanged,
  });

  final bool isAvailable;
  final bool isLoading;
  final int activeOrders;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final freelance = SessionManager.isFreelance;
    final subtitle = isAvailable
        ? (freelance
              ? 'هيوصلك إشعار بالطلبات القريبة منك'
              : 'المحل يقدر يبعتلك طلبات دلوقتي')
        : activeOrders > 0
        ? 'مش هيوصلك طلبات جديدة، كمّل الـ $activeOrders اللي معاك'
        : (freelance
              ? 'شغّله عشان تشوف الطلبات القريبة وتقبلها'
              : 'شغّله عشان المحل يقدر يبعتلك طلبات');
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: isAvailable ? DriverColors.available : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAvailable ? DriverColors.available : DriverColors.border,
          width: 1.5,
        ),
        boxShadow: [
          if (isAvailable)
            BoxShadow(
              color: DriverColors.available.withValues(alpha: .3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: InkWell(
        onTap: isLoading ? null : () => onChanged(!isAvailable),
        child: Row(
          children: [
            Icon(
              isAvailable ? Icons.power_settings_new : Icons.power_off_outlined,
              size: 36,
              color: isAvailable ? Colors.white : DriverColors.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAvailable ? 'متاح للشغل' : 'مش متاح',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: isAvailable ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isAvailable ? Colors.white : DriverColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isLoading)
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: isAvailable ? Colors.white : DriverColors.available,
                ),
              )
            else
              Transform.scale(
                scale: 1.25,
                child: Switch(
                  value: isAvailable,
                  onChanged: onChanged,
                  activeThumbColor: DriverColors.available,
                  activeTrackColor: Colors.white,
                  inactiveThumbColor: DriverColors.muted,
                  inactiveTrackColor: DriverColors.border,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
