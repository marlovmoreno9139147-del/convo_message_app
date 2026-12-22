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

  static final TextStyle bodyLarge = AppFontStyle.regular.copyWith(
    fontSize: 15,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  static final TextStyle bodyMedium = AppFontStyle.regular.copyWith(
    fontSize: 14,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  static final TextStyle inputLabel = AppFontStyle.medium.copyWith(
    fontSize: 15,
    color: AppColors.textPrimary,
  );

  static final TextStyle inputText = AppFontStyle.regular.copyWith(
    fontSize: 15,
    color: AppColors.textPrimary,
  );

  static final TextStyle inputHint = AppFontStyle.regular.copyWith(
    fontSize: 14,
    color: AppColors.textMuted,
  );

  static final TextStyle buttonLabel = AppFontStyle.semiBold.copyWith(
    fontSize: 18,
    color: AppColors.textPrimary,
  );

  static final TextStyle socialButtonLabel = AppFontStyle.bold.copyWith(
    fontSize: 15,
    color: AppColors.textPrimary,
  );

  static final TextStyle textLink = AppFontStyle.regular.copyWith(
    fontSize: 15,
    color: AppColors.textPrimary,
  );

  static final TextStyle caption = AppFontStyle.regular.copyWith(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  static final TextStyle captionMuted = AppFontStyle.regular.copyWith(
    fontSize: 13,
    color: AppColors.textMuted,
  );

  static final TextStyle captionLink = AppFontStyle.bold.copyWith(
    fontSize: 13,
    color: AppColors.link,
  );

  static final TextStyle chipLabel = AppFontStyle.medium.copyWith(
    fontSize: 10.5,
    color: AppColors.chipText,
  );

  static final TextStyle storyLabel = AppFontStyle.regular.copyWith(
    fontSize: 12.5,
    color: AppColors.textPrimary,
  );

  static final TextStyle filterChipLabel = AppFontStyle.medium.copyWith(
    fontSize: 13.5,
    color: AppColors.textPrimary,
  );

  static final TextStyle chatTitle = AppFontStyle.semiBold.copyWith(
    fontSize: 15,
    color: AppColors.textPrimary,
  );

  static final TextStyle chatSubtitle = AppFontStyle.regular.copyWith(
    fontSize: 13,
    color: AppColors.textSecondary,
  );

  static final TextStyle chatTime = AppFontStyle.regular.copyWith(
    fontSize: 12,
    color: AppColors.textSecondary,
  );

  static final TextStyle emptyTitle = AppFontStyle.semiBold.copyWith(
    fontSize: 16,
    color: AppColors.textPrimary,
  );

  static final TextStyle emptySubtitle = AppFontStyle.regular.copyWith(
    fontSize: 13.5,
    color: AppColors.textMuted,
  );

  static final TextStyle topBarTitle = AppFontStyle.medium.copyWith(
    fontSize: 19,
    color: AppColors.textPrimary,
  );

  static final TextStyle profileName = AppFontStyle.bold.copyWith(
    fontSize: 22,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  static final TextStyle profileHandle = AppFontStyle.regular.copyWith(
    fontSize: 14,
    color: AppColors.sectionLabel,
  );

  static final TextStyle sectionHeader = AppFontStyle.semiBold.copyWith(
    fontSize: 11.5,
    letterSpacing: 1.0,
    color: AppColors.sectionLabel,
  );

  static final TextStyle settingsTitle = AppFontStyle.semiBold.copyWith(
    fontSize: 15.5,
    color: AppColors.textPrimary,
  );

  static final TextStyle settingsSubtitle = AppFontStyle.regular.copyWith(
    fontSize: 12.5,
    color: AppColors.sectionLabel,
  );

  static final TextStyle toggleLabel = AppFontStyle.medium.copyWith(
    fontSize: 12.5,
    color: AppColors.sectionLabel,
  );

  static final TextStyle dangerButtonLabel = AppFontStyle.semiBold.copyWith(
    fontSize: 15,
    color: AppColors.dangerText,
  );
}
