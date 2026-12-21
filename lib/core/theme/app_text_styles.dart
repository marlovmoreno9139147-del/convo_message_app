import 'package:flutter/material.dart';
import '../constants/app_fontstyle.dart';
import 'app_colors.dart';

abstract final class AppTextStyles {
  static final TextStyle brandWordmark = AppFontStyle.bold.copyWith(
    fontSize: 22,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  static final TextStyle headingLarge = AppFontStyle.bold.copyWith(
    fontSize: 28,
    height: 1.2,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  static final TextStyle bodyMedium = AppFontStyle.regular.copyWith(
    fontSize: 14,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  static final TextStyle buttonLabel = AppFontStyle.semiBold.copyWith(
    fontSize: 18,
    color: AppColors.textPrimary,
  );

  static final TextStyle textLink = AppFontStyle.regular.copyWith(
    fontSize: 15,
    color: AppColors.textPrimary,
  );
}