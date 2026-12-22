import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

enum UsernameStatus { idle, invalid, checking, available, taken, error }

class UsernameStatusIndicator extends StatelessWidget {
  const UsernameStatusIndicator({
    super.key,
    required this.status,
    this.message,
  });

  final UsernameStatus status;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (status == UsernameStatus.idle) {
      return const SizedBox.shrink();
    }

    final (Widget leading, Color textColor, String fallback) = switch (status) {
      UsernameStatus.checking => (
        const SizedBox(
          width: 13,
          height: 13,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: AppColors.primary,
          ),
        ),
        AppColors.sectionLabel,
        'Checking availability...',
      ),
      UsernameStatus.available => (
        const Icon(
          Icons.check_circle_rounded,
          size: 15,
          color: AppColors.success,
        ),
        AppColors.success,
        'Username is available.',
      ),
      UsernameStatus.taken => (
        const Icon(
          Icons.error_outline_rounded,
          size: 15,
          color: AppColors.dangerText,
        ),
        AppColors.dangerText,
        'That username is already taken.',
      ),
      UsernameStatus.invalid => (
        const Icon(
          Icons.error_outline_rounded,
          size: 15,
          color: AppColors.dangerText,
        ),
        AppColors.dangerText,
        'Enter a valid username.',
      ),
      UsernameStatus.error => (
        const Icon(
          Icons.info_outline_rounded,
          size: 15,
          color: AppColors.sectionLabel,
        ),
        AppColors.sectionLabel,
        'Could not check right now. We will verify when you save.',
      ),
      UsernameStatus.idle => (
        const SizedBox.shrink(),
        AppColors.sectionLabel,
        '',
      ),
    };

    return Padding(
      padding: const EdgeInsets.only(left: 2, top: 6),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              message ?? fallback,
              style: AppTextStyles.settingsSubtitle.copyWith(
                color: textColor,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
