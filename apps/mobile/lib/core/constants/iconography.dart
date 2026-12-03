import 'package:flutter/material.dart';

import 'colors.dart';

/// Shared icon sizing and colour tokens for the Moozhayil icon system.
abstract final class AppIconography {
  static const double sizeSm = 20;
  static const double sizeMd = 22;
  static const double sizeLg = 24;

  /// Top-bar utility controls (search, wishlist, bag).
  static const double sizeNavUtility = 22;

  static const Color active = AppColors.brandBurgundy;
  static const Color inactive = AppColors.textSecondary;
  static const Color subtle = AppColors.textPrimary;
  static const Color navUtility = AppColors.textPrimary;
  static const Color accent = AppColors.gold;
}
