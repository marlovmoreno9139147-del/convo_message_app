import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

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

  InputDecoration _fieldDecoration(String hint) {
    final radius = BorderRadius.circular(10);
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.inputHint,
      filled: true,
      fillColor: AppColors.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.dangerText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      title: Text('Delete account?', style: AppTextStyles.settingsTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This permanently deletes your profile, releases your username, and removes your Convo account. This cannot be undone.',
            style: AppTextStyles.settingsSubtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          if (widget.requiresPassword) ...[
            TextField(
              controller: _passwordController,
              obscureText: true,
              style: AppTextStyles.inputText,
              onChanged: (_) => setState(() {}),
              decoration: _fieldDecoration('Enter current password'),
            ),
            const SizedBox(height: AppSpacing.s12),
          ] else ...[
            Text(
              'You will be asked to re-confirm with ${widget.reauthProviderLabel}.',
              style: AppTextStyles.settingsSubtitle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          TextField(
            controller: _confirmController,
            textCapitalization: TextCapitalization.characters,
            style: AppTextStyles.inputText,
            onChanged: (_) => setState(() {}),
            decoration: _fieldDecoration('Type DELETE to confirm'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.toggleLabel.copyWith(
              color: AppColors.textSecondary,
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
              color: _canConfirm ? AppColors.dangerText : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
