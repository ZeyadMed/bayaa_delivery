import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/helpers/image_picker_helper.dart';
import '../../../../core/local/session_manager.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../extensions/context_extension.dart';
import '../../../freelance/models/freelance_document.dart';
import '../../../home/presentation/logic/home_cubit.dart';
import '../../../shared/data/driver_api.dart';
import '../../../freelance/models/wallet_model.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/models/driver_stats_model.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../logic/profile_cubit.dart';

/// Photo, vehicle, store, logout. Name, phone and vehicle are read-only: the
/// store owner edits them (freelance: the admin; their documents are shown).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCubit(getIt<DriverApi>()),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialogGlobal(
      title: 'تسجيل الخروج',
      message: 'متأكد إنك عايز تسجّل خروج؟\nمش هيوصلك طلبات لحد ما تدخل تاني.',
      confirmText: 'خروج',
      cancelText: 'رجوع',
    );
    if (!confirmed || !context.mounted) return;
    await context.read<ProfileCubit>().logout();
    if (context.mounted) context.go(Routes.start);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (p, c) => c.messageTick != p.messageTick && c.message != null,
      listener: (context, state) => state.messageIsError
          ? context.showErrorMessage(state.message!)
          : context.showSuccessMessage(state.message!),
      child: Scaffold(
        backgroundColor: DriverColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text(
            'حسابي',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        body: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, home) {
            final driver = home.driver;
            if (driver == null) {
              return Center(
                child: home.errorMessage != null
                    ? MessageView.error(
                        message: home.errorMessage!,
                        onRetry: context.read<HomeCubit>().load,
                      )
                    : const CircularProgressIndicator(),
              );
            }
            return RefreshIndicator(
              onRefresh: context.read<HomeCubit>().loadProfile,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _AvatarHeader(driver: driver),
                  if (home.stats != null) ...[
                    const SizedBox(height: 6),
                    _RatingRow(stats: home.stats!),
                  ],
                  const SizedBox(height: 16),
                  if (SessionManager.isFreelance && home.stats != null) ...[
                    _WalletSection(stats: home.stats!),
                    const SizedBox(height: 12),
                  ],
                  SectionCard(
                    title: 'بياناتي',
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.person_outline,
                          label: 'الاسم',
                          value: driver.fullName,
                        ),
                        _InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'الموبايل',
                          value: driver.phoneNumber,
                          ltr: true,
                        ),
                        if (SessionManager.isFreelance) ...[
                          _InfoRow(
                            icon: Icons.badge_outlined,
                            label: 'الرقم القومي',
                            value: driver.nationalId ?? '-',
                            ltr: true,
                          ),
                          _InfoRow(
                            icon: Icons.verified_user_outlined,
                            label: 'الحساب',
                            value: 'دليفري حر • ${driver.status?.label ?? '-'}',
                          ),
                        ] else
                          _InfoRow(
                            icon: Icons.storefront_outlined,
                            label: 'شغال مع',
                            value: driver.vendorName ?? '-',
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'العربية',
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.two_wheeler,
                          label: 'النوع',
                          value: driver.vehicleType ?? '-',
                        ),
                        _InfoRow(
                          icon: Icons.pin_outlined,
                          label: 'رقم اللوحة',
                          value: driver.vehiclePlate ?? '-',
                        ),
                      ],
                    ),
                  ),
                  if (SessionManager.isFreelance &&
                      driver.documents != null) ...[
                    const SizedBox(height: 12),
                    _DocumentsSection(driver: driver),
                  ],
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      SessionManager.isFreelance
                          ? 'حسابك متراجع ومفعّل، فلو محتاج تعدّل بياناتك أو صورك '
                                'تواصل مع الإدارة.'
                          : 'الاسم والموبايل وبيانات العربية صاحب المحل هو اللي بيعدّلها. '
                                'لو فيه حاجة غلط كلّمه.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: DriverColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'عضو من',
                          value: formatDateTime(driver.createdAt),
                        ),
                        _InfoRow(
                          icon: Icons.login,
                          label: 'آخر دخول',
                          value: formatDateTime(driver.lastLoginAt),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DriverColors.danger,
                      side: const BorderSide(color: DriverColors.danger),
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _logout(context),
                    icon: const Icon(Icons.logout),
                    label: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AvatarHeader extends StatelessWidget {
  const _AvatarHeader({required this.driver});

  final DriverModel driver;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProfileCubit>();
    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 52,
              backgroundColor: DriverColors.primary,
              backgroundImage: driver.imageUrl != null
                  ? CachedNetworkImageProvider(driver.imageUrl!)
                  : null,
              child: driver.imageUrl == null
                  ? Text(
                      driver.initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
            ),
            // The freelance API has no photo endpoint (PUT documents is for
            // accounts under review only).
            if (!SessionManager.isFreelance)
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: BlocBuilder<ProfileCubit, ProfileState>(
                  buildWhen: (p, c) => p.isUploading != c.isUploading,
                  builder: (context, state) => Material(
                    color: DriverColors.available,
                    shape: const CircleBorder(
                      side: BorderSide(color: Colors.white, width: 3),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: state.isUploading
                          ? null
                          : () => ImagePickerHelper.showImagePicker(context, (
                              file,
                            ) {
                              if (file != null) cubit.updateImage(file);
                            }),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: state.isUploading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          driver.fullName,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        if (!driver.isActive)
          const Text(
            'الحساب موقوف',
            style: TextStyle(color: DriverColors.danger),
          ),
      ],
    );
  }
}

/// "★ 4.6 (23 تقييم)" or "لسه مفيش تقييمات".
class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.stats});

  final DriverStatsModel stats;

  @override
  Widget build(BuildContext context) {
    if (!stats.hasRatings) {
      return const Text(
        'لسه مفيش تقييمات',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12.5, color: DriverColors.muted),
      );
    }
    final rating = stats.averageRating;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : rating >= i - .5
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: 20,
            color: Colors.amber.shade700,
          ),
        const SizedBox(width: 6),
        Text(
          rating.toStringAsFixed(1),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 4),
        Text(
          '(${stats.ratingsCount} تقييم)',
          style: const TextStyle(fontSize: 12.5, color: DriverColors.muted),
        ),
      ],
    );
  }
}

/// Freelance: balance + earnings, opens the wallet.
class _WalletSection extends StatelessWidget {
  const _WalletSection({required this.stats});

  final DriverStatsModel stats;

  @override
  Widget build(BuildContext context) {
    final owes = stats.balance < 0;
    return SectionCard(
      title: 'المحفظة',
      trailing: TextButton(
        onPressed: () => context.push(Routes.freelanceWallet),
        child: const Text('الحركات'),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.account_balance_outlined,
            label: 'الرصيد',
            value: walletBalanceLabel(stats.balance),
          ),
          _InfoRow(
            icon: Icons.trending_up,
            label: 'ربح النهارده',
            value: formatMoney(stats.todayEarnings),
          ),
          _InfoRow(
            icon: Icons.calendar_month_outlined,
            label: 'ربح الشهر',
            value: formatMoney(stats.monthEarnings),
          ),
          if (owes)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'سلّم الكاش اللي معاك للمنصة عشان رصيدك يتقفل.',
                style: TextStyle(fontSize: 12, color: DriverColors.danger),
              ),
            ),
        ],
      ),
    );
  }
}

/// Freelance: the uploaded documents, read-only. Tap to see one full size.
class _DocumentsSection extends StatelessWidget {
  const _DocumentsSection({required this.driver});

  final DriverModel driver;

  @override
  Widget build(BuildContext context) {
    final docs = [
      for (final doc in FreelanceDocument.values)
        if (doc != FreelanceDocument.personalPhoto && doc.urlOf(driver) != null)
          (label: doc.label, url: doc.urlOf(driver)!),
    ];
    return SectionCard(
      title: 'الورق',
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .85,
        children: [
          for (final d in docs)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => Dialog(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InteractiveViewer(
                        child: CachedNetworkImage(imageUrl: d.url),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          d.label,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: d.url,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => const ColoredBox(
                          color: DriverColors.background,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: DriverColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.ltr = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: DriverColors.muted),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: DriverColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              textDirection: ltr ? TextDirection.ltr : null,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
