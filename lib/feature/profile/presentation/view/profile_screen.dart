import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/helpers/image_picker_helper.dart';
import '../../../../core/routes/routes.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../extensions/context_extension.dart';
import '../../../home/presentation/logic/home_cubit.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/state_views.dart';
import '../logic/profile_cubit.dart';

/// Photo, vehicle, store, logout. Name, phone and vehicle are read-only: the
/// store owner edits them.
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
    if (context.mounted) context.go(Routes.login);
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
                  const SizedBox(height: 16),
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
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'الاسم والموبايل وبيانات العربية صاحب المحل هو اللي بيعدّلها. '
                      'لو فيه حاجة غلط كلّمه.',
                      style: TextStyle(fontSize: 12, color: DriverColors.muted),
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
