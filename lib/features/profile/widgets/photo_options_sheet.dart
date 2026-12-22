import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

enum PhotoOption { gallery, remove }

abstract final class PhotoOptionsSheet {
  static Future<PhotoOption?> show(
    BuildContext context, {
    required bool hasCurrentPhoto,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<PhotoOption>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.s12,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.cardBorder,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  'Profile photo',
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                ),
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: palette.textPrimary,
                ),
                title: Text(
                  'Choose from gallery',
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                    fontSize: 15,
                  ),
                ),
                subtitle: Text(
                  'JPEG, PNG, or WebP (max 5 MB)',
                  style: AppTextStyles.settingsSubtitle.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(PhotoOption.gallery),
              ),
              if (hasCurrentPhoto)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  ),
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: palette.dangerText,
                  ),
                  title: Text(
                    'Remove photo',
                    style: AppTextStyles.dangerButtonLabel.copyWith(
                      color: palette.dangerText,
                    ),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(PhotoOption.remove),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
