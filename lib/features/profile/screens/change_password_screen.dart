import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../widgets/password_input_field.dart';
import '../widgets/password_requirement_chips.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.isCreatingPassword = false});

  final bool isCreatingPassword;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final AuthService _authService = AuthService();

  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isSaving = false;
  bool _submitted = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? get _currentPasswordError {
    if (widget.isCreatingPassword || !_submitted) return null;
    if (_currentPasswordController.text.isEmpty) {
      return 'Please enter your current password.';
    }
    return null;
  }

  String? get _newPasswordError {
    if (!_submitted) return null;
    final next = _newPasswordController.text;
    if (!PasswordRules.isValid(next)) {
      return 'Please meet all password requirements above.';
    }
    if (!widget.isCreatingPassword && next == _currentPasswordController.text) {
      return 'New password must be different from your current password.';
    }
    return null;
  }

  String? get _confirmPasswordError {
    final confirm = _confirmPasswordController.text;
    if (confirm.isEmpty && !_submitted) return null;
    if (confirm != _newPasswordController.text) {
      return 'Passwords do not match.';
    }
    return null;
  }

  bool get _canSubmit {
    if (_isSaving) return false;
    final currentOk =
        widget.isCreatingPassword || _currentPasswordController.text.isNotEmpty;
    final next = _newPasswordController.text;
    final newOk =
        PasswordRules.isValid(next) &&
        (widget.isCreatingPassword || next != _currentPasswordController.text);
    final confirmOk =
        _confirmPasswordController.text == next && next.isNotEmpty;
    return currentOk && newOk && confirmOk;
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_canSubmit) return;

    setState(() => _isSaving = true);
    try {
      if (widget.isCreatingPassword) {
        await _authService.setPasswordForAccount(
          newPassword: _newPasswordController.text,
        );
      } else {
        await _authService.changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );
      }

      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        widget.isCreatingPassword
            ? 'Password added to your account.'
            : 'Password updated successfully.',
      );
      Navigator.of(context).pop(true);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update password.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final email = _authService.currentUser?.email ?? '';
    final title = widget.isCreatingPassword
        ? 'Set password'
        : 'Change password';

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          AppTopBar(title: title),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: palette.cardBg,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.cardRadius,
                            ),
                            border: Border.all(color: palette.cardBorder),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                size: 20,
                                color: palette.link,
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Text(
                                  widget.isCreatingPassword
                                      ? 'Add a password so you can also sign in with $email.'
                                      : 'Choose a strong password you do not use elsewhere.',
                                  style: AppTextStyles.settingsSubtitle
                                      .copyWith(
                                        color: palette.sectionLabel,
                                        fontSize: 13,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (!widget.isCreatingPassword) ...[
                          PasswordInputField(
                            label: 'Current password',
                            controller: _currentPasswordController,
                            hintText: 'Enter current password',
                            enabled: !_isSaving,
                            errorText: _currentPasswordError,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        PasswordInputField(
                          label: 'New password',
                          controller: _newPasswordController,
                          hintText: 'Create a strong password',
                          enabled: !_isSaving,
                          errorText: _newPasswordError,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        PasswordRequirementChips(
                          password: _newPasswordController.text,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PasswordInputField(
                          label: 'Confirm password',
                          controller: _confirmPasswordController,
                          hintText: 'Re-enter new password',
                          enabled: !_isSaving,
                          textInputAction: TextInputAction.done,
                          errorText: _confirmPasswordError,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        AppPrimaryButton(
                          label: _isSaving
                              ? 'Saving...'
                              : (widget.isCreatingPassword
                                    ? 'Set Password'
                                    : 'Update Password'),
                          onPressed: _canSubmit ? _handleSubmit : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
