import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';

Future<void> showMicPermissionDialog(
  BuildContext context,
  String message,
) async {
  final shouldOpen = await showDialog<bool>(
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
          'Microphone Access Needed',
          style: AppTextStyles.settingsTitle.copyWith(
            color: palette.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: AppTextStyles.settingsSubtitle.copyWith(
            color: palette.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: AppTextStyles.toggleLabel.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Open Settings',
              style: AppTextStyles.toggleLabel.copyWith(
                color: palette.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    },
  );

  if (shouldOpen == true) {
    await openAppSettings();
  }
}
