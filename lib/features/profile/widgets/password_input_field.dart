import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class PasswordInputField extends StatefulWidget {
  const PasswordInputField({
    super.key,
    required this.label,
    required this.controller,
    required this.hintText,
    this.errorText,
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final String? errorText;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;

  @override
  State<PasswordInputField> createState() => _PasswordInputFieldState();
}

class _PasswordInputFieldState extends State<PasswordInputField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderRadius = BorderRadius.circular(AppSpacing.inputRadius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: AppSpacing.sm),
          child: Text(
            widget.label.toUpperCase(),
            style: AppTextStyles.sectionHeader.copyWith(
              color: palette.sectionLabel,
            ),
          ),
        ),
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: _obscured,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: widget.textInputAction,
          onChanged: widget.onChanged,
          style: AppTextStyles.inputText.copyWith(color: palette.textPrimary),
          cursorColor: palette.primary,
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: AppTextStyles.inputHint.copyWith(
              color: palette.textMuted,
            ),
            errorText: widget.errorText,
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
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscured = !_obscured),
              tooltip: _obscured ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscured
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: palette.textMuted,
              ),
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
