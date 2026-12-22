import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

abstract final class DiscardChangesDialog {
  static Future<bool> show(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;

        return AlertDialog(
          backgroundColor: palette.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: BorderSide(color: palette.cardBorder),
          ),
          title: Text(
            'Discard changes?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'You have unsaved profile changes. Leave without saving?',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Keep editing',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Discard',
                style: AppTextStyles.dangerButtonLabel.copyWith(
                  color: palette.dangerText,
                ),
              ),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }
}
