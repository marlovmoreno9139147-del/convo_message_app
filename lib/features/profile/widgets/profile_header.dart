import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.displayName,
    required this.handle,
    this.photoUrl,
    required this.onChangePhoto,
  });

  final String displayName;
  final String handle;
  final String? photoUrl;
  final VoidCallback onChangePhoto;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      children: [
        AppAvatar(
          size: AppSpacing.avatarXl,
          imageUrl: photoUrl,
          badgeRight: 2,
          badgeBottom: 2,
          onTap: onChangePhoto,
          badge: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.badgeBg,
              border: Border.all(color: palette.background, width: 3),
            ),
            child: Icon(
              Icons.camera_alt_rounded,
              size: 16,
              color: palette.badgeIcon,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          displayName,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.profileName.copyWith(color: palette.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          handle,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.profileHandle.copyWith(
            color: palette.sectionLabel,
          ),
        ),
      ],
    );
  }
}
