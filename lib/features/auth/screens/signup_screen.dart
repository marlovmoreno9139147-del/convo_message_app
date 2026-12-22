import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/atoms/app_brand_mark.dart';
import '../../../shared/widgets/atoms/app_divider_label.dart';
import '../../../shared/widgets/atoms/app_google_icon.dart';
import '../../../shared/widgets/atoms/app_social_button.dart';
import '../widgets/auth_footer_link.dart';
import '../widgets/signup_form.dart';
import 'login_screen.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  void _handleCreateAccount(String email, String password) {
    // TODO: Connect FirebaseAuth.instance.createUserWithEmailAndPassword.
    debugPrint('Create Account tapped for $email');
  }

  void _handleGoogleSignUp() {
    // TODO: Connect Google Sign-In + FirebaseAuth credential flow.
    debugPrint('Continue with Google tapped.');
  }

  void _handleFacebookSignUp() {
    // TODO: Connect FacebookAuthProvider sign-in flow.
    debugPrint('Continue with Facebook tapped.');
  }

  void _handleGoToLogin(BuildContext context) {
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
                    style: AppTextStyles.headingLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Join Convo and start chatting instantly',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SignUpForm(onSubmit: _handleCreateAccount),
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
                          onPressed: _handleGoogleSignUp,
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
                          onPressed: _handleFacebookSignUp,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthFooterLink(
                    prompt: 'Already have an account?',
                    actionLabel: 'Login',
                    onTap: () => _handleGoToLogin(context),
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
