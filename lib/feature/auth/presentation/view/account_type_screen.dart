import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/local/session_manager.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/utils/image.dart';
import '../../../shared/widgets/driver_colors.dart';

/// First screen when logged out: which account the driver has. The choice
/// picks the API (`TalabatDriver` or `TalabatFreelanceDriver`) and is saved
/// with the token.
class AccountTypeScreen extends StatelessWidget {
  const AccountTypeScreen({super.key});

  Future<void> _choose(BuildContext context, AccountType type) async {
    await SessionManager.selectAccountType(type);
    if (context.mounted) context.push(Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Image.asset(
                    Images.deliveryLogo,
                    width: 220,
                    semanticLabel: 'بيّاع دليفري',
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'أهلاً بيك يا كابتن',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'انت شغال إزاي؟',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: DriverColors.muted),
                ),
                const SizedBox(height: 28),
                _TypeCard(
                  icon: Icons.storefront_outlined,
                  color: DriverColors.primary,
                  title: 'مندوب تبع محل',
                  subtitle: 'المحل سجّلك عنده وبيبعتلك طلباته',
                  onTap: () => _choose(context, AccountType.store),
                ),
                const SizedBox(height: 14),
                _TypeCard(
                  icon: Icons.two_wheeler,
                  color: DriverColors.available,
                  title: 'دليفري حر',
                  subtitle: 'سجّل بنفسك واقبل طلبات المحلات القريبة منك اللي ملهاش مناديب',
                  onTap: () => _choose(context, AccountType.freelance),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DriverColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withValues(alpha: .12),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: DriverColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: DriverColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
