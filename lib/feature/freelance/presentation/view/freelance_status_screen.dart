import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/http/failure.dart';
import '../../../../core/local/session_manager.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/utils/image.dart';
import '../../../../extensions/context_extension.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../../services/freelance_session.dart';

/// Freelance account not (yet) Approved: "حسابك تحت المراجعة" (Pending) or
/// "تم رفض طلبك" with the reason (Rejected). Also the app start screen in
/// freelance mode: it reads the profile and [FreelanceSession] goes home
/// when Approved, or to the suspended screen.
class FreelanceStatusScreen extends StatefulWidget {
  const FreelanceStatusScreen({super.key});

  @override
  State<FreelanceStatusScreen> createState() => _FreelanceStatusScreenState();
}

class _FreelanceStatusScreenState extends State<FreelanceStatusScreen> {
  bool _refreshing = false;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    _refreshing = true;
    _load();
  }

  Future<void> _refresh({bool showResult = false}) async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _failure = null;
    });
    await _load(showResult: showResult);
  }

  Future<void> _load({bool showResult = false}) async {
    final before = FreelanceSession.status;
    final failure = await FreelanceSession.refreshAndRoute();
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _failure = failure;
    });
    if (showResult && failure == null && FreelanceSession.status == before) {
      context.showSuccessMessage(
        before == FreelanceStatus.rejected
            ? 'لسه محتاج تعدّل بياناتك'
            : 'لسه بنراجع حسابك، هنبلّغك أول ما يتقبل',
        icon: Icons.hourglass_top,
      );
    }
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialogGlobal(
      title: 'تسجيل الخروج',
      message: 'متأكد إنك عايز تسجّل خروج؟',
      confirmText: 'خروج',
      cancelText: 'رجوع',
    );
    if (!confirmed) return;
    await SessionManager.clearSession();
    if (mounted) context.go(Routes.start);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DriverModel?>(
      valueListenable: FreelanceSession.driver,
      builder: (context, driver, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () => _refresh(showResult: true),
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 48,
                    ),
                    child: Center(child: _content(driver)),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _content(DriverModel? driver) {
    final status = driver?.status;
    if (driver == null || status == null) {
      if (_failure != null && !_refreshing) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MessageView.error(
              message: _failure!.message,
              onRetry: () => _refresh(),
            ),
            TextButton(onPressed: _logout, child: const Text('تسجيل الخروج')),
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(Images.deliveryLogo, width: 180),
          const SizedBox(height: 24),
          const CircularProgressIndicator(),
        ],
      );
    }

    return switch (status) {
      FreelanceStatus.pending => _StatusBody(
        icon: Icons.hourglass_top_rounded,
        color: DriverColors.warning,
        background: DriverColors.warningSoft,
        title: 'حسابك تحت المراجعة',
        message:
            'استلمنا بياناتك وصورك، والإدارة بتراجعها دلوقتي. '
            'هيوصلك إشعار أول ما حسابك يتقبل وتقدر تبدأ تستقبل طلبات.',
        footnote: 'اتبعت ${formatDateTime(driver.createdAt)}',
        primaryLabel: 'تحديث',
        primaryIcon: Icons.refresh,
        onPrimary: () => _refresh(showResult: true),
        secondaryLabel: 'تعديل البيانات',
        onSecondary: () => context.push(Routes.freelanceDocuments),
        isLoading: _refreshing,
        onLogout: _logout,
      ),
      FreelanceStatus.rejected => _StatusBody(
        icon: Icons.cancel_outlined,
        color: DriverColors.danger,
        background: Colors.red.shade50,
        title: 'تم رفض طلبك',
        reason: driver.statusReason ?? 'من غير سبب، كلّم الإدارة',
        message: 'عدّل البيانات أو الصور اللي فيها مشكلة وابعت تاني.',
        footnote: driver.reviewedAt != null
            ? 'اتراجع ${formatDateTime(driver.reviewedAt)}'
            : null,
        primaryLabel: 'عدّل وابعت تاني',
        primaryIcon: Icons.edit_outlined,
        onPrimary: () => context.push(Routes.freelanceDocuments),
        secondaryLabel: 'تحديث',
        onSecondary: () => _refresh(showResult: true),
        isLoading: _refreshing,
        onLogout: _logout,
      ),
      // Normally replaced right away by home.
      FreelanceStatus.approved => _StatusBody(
        icon: Icons.verified_rounded,
        color: DriverColors.available,
        background: DriverColors.availableSoft,
        title: 'تم قبول حسابك',
        message: 'تقدر تبدأ تستقبل طلبات دلوقتي.',
        primaryLabel: 'يلا نبدأ',
        primaryIcon: Icons.arrow_back,
        onPrimary: () => context.go(Routes.home),
        isLoading: false,
        onLogout: _logout,
      ),
      // FreelanceSession logs out and opens the suspended screen.
      FreelanceStatus.suspended => const CircularProgressIndicator(),
    };
  }
}

class _StatusBody extends StatelessWidget {
  const _StatusBody({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    required this.isLoading,
    required this.onLogout,
    this.reason,
    this.footnote,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String message;
  final String? reason;
  final String? footnote;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool isLoading;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 72, color: color),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        if (reason != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: .4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'السبب',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason!,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            height: 1.6,
            color: DriverColors.muted,
          ),
        ),
        if (footnote != null) ...[
          const SizedBox(height: 6),
          Text(
            footnote!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: DriverColors.muted),
          ),
        ],
        const SizedBox(height: 28),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: DriverColors.primary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: isLoading ? null : onPrimary,
          icon: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Icon(primaryIcon),
          label: Text(
            primaryLabel,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        if (secondaryLabel != null) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: isLoading ? null : onSecondary,
            child: Text(secondaryLabel!),
          ),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: onLogout,
          style: TextButton.styleFrom(foregroundColor: DriverColors.muted),
          child: const Text('تسجيل الخروج'),
        ),
      ],
    );
  }
}

/// "حسابك موقوف": login refused with 401, a Suspended status, or 403 on the
/// profile. The session is already cleared.
class FreelanceSuspendedScreen extends StatelessWidget {
  const FreelanceSuspendedScreen({super.key, this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.block_rounded,
                      size: 72,
                      color: DriverColors.danger,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'حسابك موقوف',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Text(
                  (reason != null && reason!.trim().isNotEmpty)
                      ? reason!
                      : 'الإدارة وقّفت حسابك. لو شايف إن ده غلط كلّم الإدارة.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: DriverColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverColors.primary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => context.go(Routes.start),
                  child: const Text(
                    'رجوع لتسجيل الدخول',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
