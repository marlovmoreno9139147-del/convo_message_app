import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../atoms/group_avatar_picker.dart';

class GroupNameInputSection extends StatelessWidget {
  const GroupNameInputSection({
    super.key,
    required this.controller,
    required this.onPickPhoto,
    this.groupPhotoBytes,
    this.maxLength = 48,
  });

  final TextEditingController controller;
  final VoidCallback onPickPhoto;
  final Uint8List? groupPhotoBytes;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GroupAvatarPicker(
            imageBytes: groupPhotoBytes,
            onTap: onPickPhoto,
            size: 56,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Group name',
                      style: AppTextStyles.inputLabel.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Optional',
                      style: AppTextStyles.captionMuted.copyWith(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: controller,
                  maxLength: maxLength,
                  textInputAction: TextInputAction.next,
                  style: AppTextStyles.inputText.copyWith(
                    color: palette.textPrimary,
                    fontSize: 14.5,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Enter a group name',
                    hintStyle: AppTextStyles.inputHint.copyWith(
                      color: palette.textMuted,
                    ),
                    filled: true,
                    fillColor: palette.inputFill,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.inputRadius,
                      ),
                      borderSide: BorderSide(color: palette.inputBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.inputRadius,
                      ),
                      borderSide: BorderSide(
                        color: palette.primary,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
