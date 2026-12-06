import 'package:flutter/material.dart';

import '../../../core/utils/colors.dart';

/// Colors of the driver screens, on top of [AppColors].
abstract final class DriverColors {
  static const Color primary = AppColors.mainColor;
  static const Color available = Color(0xFF16A34A);
  static const Color availableSoft = Color(0xFFDCFCE7);
  static const Color cash = AppColors.korangecolor;
  static const Color cashSoft = Color(0xFFFFEDD5);
  static const Color paid = Color(0xFF0E7490);
  static const Color paidSoft = Color(0xFFCFFAFE);
  static const Color background = AppColors.kgrey;
  static const Color card = Colors.white;
  static const Color muted = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
}
