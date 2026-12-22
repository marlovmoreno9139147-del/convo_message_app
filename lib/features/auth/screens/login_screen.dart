import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/atoms/app_brand_mark.dart';
import '../../../shared/widgets/atoms/app_divider_label.dart';
import '../../../shared/widgets/atoms/app_google_icon.dart';
import '../../../shared/widgets/atoms/app_social_button.dart';
import '../widgets/auth_footer_link.dart';
import '../widgets/login_form.dart';
import 'signup_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _handleLogin(String email, String password) {
    // TODO: Connect FirebaseAuth.instance.signInWithEmailAndPassword.
    debugPrint('Log In tapped for $email');
  }

  void _handleForgotPassword() {
    // TODO: Navigate to Forgot Password screen.
    debugPrint('Forgot password tapped.');
  }

  void _handleGoogleSignIn() {
    // TODO: Connect Google Sign-In + FirebaseAuth credential flow.
    debugPrint('Continue with Google tapped.');
  }

  void _handleFacebookSignIn() {
    // TODO: Connect FacebookAuthProvider sign-in flow.
    debugPrint('Continue with Facebook tapped.');
  }

  void _handleSignUp(BuildContext context) {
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
              physics: const ClampingScrollPhysics(),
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
                          onPressed: _handleGoogleSignIn,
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
                          onPressed: _handleFacebookSignIn,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthFooterLink(
                    prompt: "Don't have any account?",
                    actionLabel: 'Sign Up',
                    onTap: () => _handleSignUp(context),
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
