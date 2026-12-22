import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class DeleteAccountConfirmation {
  const DeleteAccountConfirmation({this.currentPassword});
  final String? currentPassword;
}

abstract final class DeleteAccountDialog {
  static Future<DeleteAccountConfirmation?> show(
    BuildContext context, {
    required bool requiresPassword,
    required String reauthProviderLabel,
  }) {
    return showDialog<DeleteAccountConfirmation>(
      context: context,
      builder: (_) => _DeleteAccountDialogBody(
        requiresPassword: requiresPassword,
        reauthProviderLabel: reauthProviderLabel,
      ),
    );
  }
}

class _DeleteAccountDialogBody extends StatefulWidget {
  const _DeleteAccountDialogBody({
    required this.requiresPassword,
    required this.reauthProviderLabel,
  });

  final bool requiresPassword;
  final String reauthProviderLabel;

  @override
  State<_DeleteAccountDialogBody> createState() =>
      _DeleteAccountDialogBodyState();
}

class _DeleteAccountDialogBodyState extends State<_DeleteAccountDialogBody> {
  final TextEditingController _confirmController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _confirmController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _canConfirm {
    final typedDelete =
        _confirmController.text.trim().toUpperCase() == 'DELETE';
    final passwordReady =
        !widget.requiresPassword || _passwordController.text.isNotEmpty;
    return typedDelete && passwordReady;
  }

  InputDecoration _fieldDecoration(String hint, ConvoPalette palette) {
    final radius = BorderRadius.circular(10);
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.inputHint.copyWith(color: palette.textMuted),
      filled: true,
      fillColor: palette.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: palette.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: palette.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: palette.dangerText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AlertDialog(
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(color: palette.cardBorder),
      ),
      title: Text(
        'Delete account?',
        style: AppTextStyles.settingsTitle.copyWith(color: palette.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This permanently deletes your profile, releases your username, and removes your Convo account. This cannot be undone.',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (widget.requiresPassword) ...[
            TextField(
              controller: _passwordController,
              obscureText: true,
              style: AppTextStyles.inputText.copyWith(
                color: palette.textPrimary,
              ),
              cursorColor: palette.primary,
              onChanged: (_) => setState(() {}),
              decoration: _fieldDecoration('Enter current password', palette),
            ),
            const SizedBox(height: AppSpacing.s12),
          ] else ...[
            Text(
              'You will be asked to re-confirm with ${widget.reauthProviderLabel}.',
              style: AppTextStyles.settingsSubtitle.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          TextField(
            controller: _confirmController,
            textCapitalization: TextCapitalization.characters,
            style: AppTextStyles.inputText.copyWith(color: palette.textPrimary),
            cursorColor: palette.primary,
            onChanged: (_) => setState(() {}),
            decoration: _fieldDecoration('Type DELETE to confirm', palette),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: _canConfirm
              ? () => Navigator.of(context).pop(
                  DeleteAccountConfirmation(
                    currentPassword: widget.requiresPassword
                        ? _passwordController.text
                        : null,
                  ),
                )
              : null,
          child: Text(
            'Delete',
            style: AppTextStyles.dangerButtonLabel.copyWith(
              color: _canConfirm ? palette.dangerText : palette.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
