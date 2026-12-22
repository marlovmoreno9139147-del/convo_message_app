import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';

class EditProfileAvatarSection extends StatelessWidget {
  const EditProfileAvatarSection({
    super.key,
    required this.hasPhoto,
    required this.onChangePhoto,
    required this.onRemovePhoto,
    this.imageUrl,
    this.previewBytes,
    this.isDisabled = false,
  });

  final bool hasPhoto;
  final String? imageUrl;
  final Uint8List? previewBytes;
  final VoidCallback onChangePhoto;
  final VoidCallback onRemovePhoto;
  final bool isDisabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppAvatar(
          size: AppSpacing.avatarXl,
          imageUrl: imageUrl,
          imageBytes: previewBytes,
          badgeRight: 2,
          badgeBottom: 2,
          onTap: isDisabled ? null : onChangePhoto,
          badge: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.badgeBg,
              border: Border.all(color: AppColors.background, width: 3),
            ),
            child: const Icon(
              Icons.photo_library_outlined,
              size: 16,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: isDisabled ? null : onChangePhoto,
              child: Text(
                hasPhoto ? 'Change photo' : 'Choose from gallery',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: AppColors.link,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (hasPhoto) ...[
              const SizedBox(width: AppSpacing.xs),
              TextButton(
                onPressed: isDisabled ? null : onRemovePhoto,
                child: Text(
                  'Remove',
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: AppColors.dangerText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
