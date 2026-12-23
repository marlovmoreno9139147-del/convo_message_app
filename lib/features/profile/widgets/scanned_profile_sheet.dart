import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../models/user_profile.dart';

abstract final class ScannedProfileSheet {
  static Future<void> show(
    BuildContext context, {
    required String targetUid,
    required UserProfile profile,
    required VoidCallback onMessageTap,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.s12,
            AppSpacing.lg,
            AppSpacing.lg,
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
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: AppAvatar(
                  size: AppSpacing.avatarXl,
                  imageUrl: profile.hasPhoto ? profile.photoUrl : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                profile.displayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.profileName.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              if (profile.username.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  profile.handle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.profileHandle.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
              ],
              if (profile.bio.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s12),
                Text(
                  profile.bio.trim(),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsSubtitle.copyWith(
                    color: palette.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: 'Message',
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  onMessageTap();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
