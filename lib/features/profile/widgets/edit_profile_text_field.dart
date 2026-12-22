import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class EditProfileTextField extends StatelessWidget {
  const EditProfileTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.hintText,
    this.prefixText,
    this.errorText,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.showCounter = false,
    this.enabled = true,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final String? prefixText;
  final String? errorText;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final bool showCounter;
  final bool enabled;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderRadius = BorderRadius.circular(AppSpacing.inputRadius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: AppSpacing.sm),
          child: Row(
            children: [
              Text(
                label.toUpperCase(),
                style: AppTextStyles.sectionHeader.copyWith(
                  color: palette.sectionLabel,
                ),
              ),
              const Spacer(),
              if (showCounter && maxLength != null)
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, value, _) => Text(
                    '${value.text.length}/$maxLength',
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: palette.sectionLabel,
                      fontSize: 11.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
        TextField(
          controller: controller,
          enabled: enabled,
          maxLength: maxLength,
          maxLines: maxLines,
          minLines: minLines,
          autocorrect: autocorrect,
          enableSuggestions: enableSuggestions,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: AppTextStyles.inputText.copyWith(color: palette.textPrimary),
          cursorColor: palette.primary,
          buildCounter: (
            _, {
            required int currentLength,
            required bool isFocused,
            int? maxLength,
          }) => null,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTextStyles.inputHint.copyWith(
              color: palette.textMuted,
            ),
            prefixText: prefixText,
            prefixStyle: AppTextStyles.inputText.copyWith(
              color: palette.sectionLabel,
            ),
            errorText: errorText,
            errorStyle: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.dangerText,
              fontSize: 12,
            ),
            filled: true,
            fillColor: palette.inputFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: palette.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: palette.inputBorder),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: palette.cardDivider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: palette.primary, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: palette.dangerText),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: borderRadius,
              borderSide: BorderSide(color: palette.dangerText, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}
