import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_text_field.dart';
import 'password_requirements_row.dart';

class SignUpForm extends StatefulWidget {
  const SignUpForm({super.key, required this.onSubmit, this.isLoading = false});

  final void Function(String email, String password) onSubmit;
  final bool isLoading;

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _hasMinLength = false;
  bool _hasNumber = false;
  bool _hasUppercase = false;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_evaluatePasswordRules);
  }

  @override
  void dispose() {
    _passwordController.removeListener(_evaluatePasswordRules);
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _evaluatePasswordRules() {
    final text = _passwordController.text;
    final hasMinLength = text.length >= 8;
    final hasNumber = RegExp(r'[0-9]').hasMatch(text);
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(text);

    if (hasMinLength != _hasMinLength ||
        hasNumber != _hasNumber ||
        hasUppercase != _hasUppercase) {
      setState(() {
        _hasMinLength = hasMinLength;
        _hasNumber = hasNumber;
        _hasUppercase = hasUppercase;
      });
    }
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit(_emailController.text.trim(), _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Email',
            hintText: 'you@example.com',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Please enter your email';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Password',
            hintText: 'Create a password',
            controller: _passwordController,
            isPassword: true,
            autofillHints: const [AutofillHints.newPassword],
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please create a password';
              }
              if (!_hasMinLength || !_hasNumber || !_hasUppercase) {
                return 'Password must meet all requirements below';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.s12),
          PasswordRequirementsRow(
            hasMinLength: _hasMinLength,
            hasNumber: _hasNumber,
            hasUppercase: _hasUppercase,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Confirm Password',
            hintText: 'Re-enter your password',
            controller: _confirmPasswordController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => _handleSubmit(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please re-enter your password';
              }
              if (value != _passwordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          AppPrimaryButton(
            label: widget.isLoading ? 'Creating Account...' : 'Create Account',
            onPressed: widget.isLoading ? null : _handleSubmit,
          ),
        ],
      ),
    );
  }
}
