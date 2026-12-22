import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

abstract final class DiscardChangesDialog {
  static Future<bool> show(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: Text('Discard changes?', style: AppTextStyles.settingsTitle),
        content: Text(
          'You have unsaved profile changes. Leave without saving?',
          style: AppTextStyles.settingsSubtitle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Keep editing',
              style: AppTextStyles.toggleLabel.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Discard', style: AppTextStyles.dangerButtonLabel),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
