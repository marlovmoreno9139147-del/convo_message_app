import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_brand_mark.dart';
import '../../../shared/widgets/atoms/app_divider_label.dart';
import '../../../shared/widgets/atoms/app_google_icon.dart';
import '../../../shared/widgets/atoms/app_social_button.dart';
import '../../home/screens/home_screen.dart';
import '../services/auth_service.dart';
import '../widgets/auth_footer_link.dart';
import '../widgets/login_form.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> _runAuthAction(
    Future<Object?> Function() action, {
    required String successMessage,
  }) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final result = await action();
      if (!mounted || result == null) return;
      AppSnackBar.showSuccess(context, successMessage);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
        (_) => false,
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleLogin(String email, String password) {
    _runAuthAction(
      () => _authService.signInWithEmail(email: email, password: password),
      successMessage: 'Signed in as $email',
    );
  }

  void _handleGoogleSignIn() {
    _runAuthAction(
      _authService.signInWithGoogle,
      successMessage: 'Signed in with Google',
    );
  }

  void _handleFacebookSignIn() {
    _runAuthAction(
      _authService.signInWithFacebook,
      successMessage: 'Signed in with Facebook',
    );
  }

  Future<void> _handleForgotPassword() async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.inputFill,
        title: const Text('Reset password'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          style: AppTextStyles.inputText,
          decoration: const InputDecoration(hintText: 'you@example.com'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Send Link'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (email == null || email.isEmpty || !mounted) return;
    try {
      await _authService.sendPasswordReset(email);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Reset link sent to $email');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    }
  }

  void _handleSignUp() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SignUpScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.lg),
                  const Center(
                    child: AppBrandMark(
                      logoSize: AppSpacing.authLogoSize,
                      showWordmark: false,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Welcome Back!',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headingLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Login to continue your conversations',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyLarge,
                  ),
                  const SizedBox(height: 40),
                  LoginForm(
                    isLoading: _isLoading,
                    onSubmit: _handleLogin,
                    onForgotPassword: _handleForgotPassword,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const AppDividerLabel(label: 'or continue with'),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: AppSocialButton(
                          label: 'Google',
                          icon: const AppGoogleIcon(size: 20),
                          backgroundColor: AppColors.googleBg,
                          foregroundColor: AppColors.googleText,
                          onPressed: _isLoading ? null : _handleGoogleSignIn,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppSocialButton(
                          label: 'Facebook',
                          icon: const Icon(
                            Icons.facebook,
                            size: 22,
                            color: AppColors.textPrimary,
                          ),
                          backgroundColor: AppColors.facebookBg,
                          foregroundColor: AppColors.textPrimary,
                          onPressed: _isLoading ? null : _handleFacebookSignIn,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthFooterLink(
                    prompt: "Don't have any account?",
                    actionLabel: 'Sign Up',
                    onTap: _handleSignUp,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
