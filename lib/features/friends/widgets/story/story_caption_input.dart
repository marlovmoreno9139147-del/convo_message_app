import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../services/friends_service.dart';

/// Molecule: caption text field with live character counter for stories.
class StoryCaptionInput extends StatelessWidget {
  const StoryCaptionInput({
    super.key,
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Caption',
              style: AppTextStyles.inputLabel.copyWith(
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '(optional)',
              style: AppTextStyles.settingsSubtitle.copyWith(
                color: palette.sectionLabel,
              ),
            ),
            const Spacer(),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final len = value.text.length;
                return Text(
                  '$len/${FriendsService.maxStoryCaptionLength}',
                  style: AppTextStyles.captionMuted.copyWith(
                    color: len >= FriendsService.maxStoryCaptionLength
                        ? palette.dangerText
                        : palette.sectionLabel,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLength: FriendsService.maxStoryCaptionLength,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          onChanged: onChanged,
          style: AppTextStyles.inputText.copyWith(color: palette.textPrimary),
          decoration: InputDecoration(
            hintText: 'Add a short caption...',
            hintStyle: AppTextStyles.inputHint.copyWith(
              color: palette.textMuted,
            ),
            counterText: '',
            filled: true,
            fillColor: palette.inputFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              borderSide: BorderSide(color: palette.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              borderSide: BorderSide(color: palette.primary, width: 1.4),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
              borderSide: BorderSide(color: palette.cardBorder),
            ),
          ),
        ),
      ],
    );
  }
}
