import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_brand_mark.dart';
import '../../../shared/widgets/atoms/app_divider_label.dart';
import '../../../shared/widgets/atoms/app_google_icon.dart';
import '../../../shared/widgets/atoms/app_social_button.dart';
import '../../home/screens/home_screen.dart';
import '../services/auth_service.dart';
import '../widgets/auth_footer_link.dart';
import '../widgets/signup_form.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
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

  Future<void> _handleCreateAccount(String email, String password) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await _authService.signUpWithEmail(email: email, password: password);

      bool verificationSent = false;
      String? sendError;
      try {
        await _authService.sendEmailVerification();
        verificationSent = true;
      } on AuthFailure catch (e) {
        sendError = e.message;
      }

      if (!mounted) return;
      if (verificationSent) {
        AppSnackBar.showSuccess(context, 'Verification link sent to $email');
      } else if (sendError != null) {
        AppSnackBar.showError(context, sendError);
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => VerifyEmailScreen(initialEmailSent: verificationSent),
        ),
        (_) => false,
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleGoogleSignUp() {
    _runAuthAction(
      _authService.signInWithGoogle,
      successMessage: 'Signed in with Google',
    );
  }

  void _handleFacebookSignUp() {
    _runAuthAction(
      _authService.signInWithFacebook,
      successMessage: 'Signed in with Facebook',
    );
  }

  void _handleGoToLogin() {
    if (_isLoading) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(overscroll: false),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    const Center(
                      child: AppBrandMark(
                        logoSize: AppSpacing.authLogoSize,
                        showWordmark: false,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Create your account',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.headingLarge.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Join Convo and start chatting instantly',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SignUpForm(
                      isLoading: _isLoading,
                      onSubmit: _handleCreateAccount,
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
                            onPressed: _isLoading ? null : _handleGoogleSignUp,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppSocialButton(
                            label: 'Facebook',
                            icon: const Icon(
                              Icons.facebook,
                              size: 22,
                              color: Colors.white,
                            ),
                            backgroundColor: AppColors.facebookBg,
                            foregroundColor: Colors.white,
                            onPressed: _isLoading
                                ? null
                                : _handleFacebookSignUp,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AuthFooterLink(
                      prompt: 'Already have an account?',
                      actionLabel: 'Login',
                      onTap: _handleGoToLogin,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
