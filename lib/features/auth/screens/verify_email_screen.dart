import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_underlined_text_button.dart';
import '../../home/screens/home_screen.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, this.initialEmailSent = false});

  /// Pass `true` right after Sign Up so the resend button starts on cooldown.
  final bool initialEmailSent;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const int _resendCooldownSeconds = 60;
  static const Duration _pollInterval = Duration(seconds: 4);

  final AuthService _authService = AuthService();

  Timer? _pollTimer;
  Timer? _cooldownTimer;

  bool _isChecking = false;
  bool _isSilentPolling = false;
  bool _isResending = false;
  bool _isSigningOut = false;
  bool _isRedirecting = false;
  int _resendCooldown = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmailSent) {
      _startResendCooldown();
    }
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      _checkVerification(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = _resendCooldownSeconds);

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _checkVerification({bool silent = false}) async {
    if (_isRedirecting || _isSigningOut || _isResending) return;
    if (_isChecking || _isSilentPolling) return;

    if (silent) {
      _isSilentPolling = true;
    } else {
      setState(() => _isChecking = true);
    }

    try {
      final user = await _authService.reloadUser();
      if (!mounted || _isRedirecting) return;

      if (user == null) {
        _goToLogin();
        return;
      }

      if (user.emailVerified) {
        _isRedirecting = true;
        _pollTimer?.cancel();
        _cooldownTimer?.cancel();
        AppSnackBar.showSuccess(context, 'Email verified! Welcome to Convo.');
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
          (_) => false,
        );
        return;
      }

      if (!silent) {
        AppSnackBar.showError(
          context,
          'Email is not verified yet. Please check your inbox or spam folder.',
        );
      }
    } on AuthFailure catch (e) {
      if (!silent && mounted) {
        AppSnackBar.showError(context, e.message);
      }
    } catch (_) {
      if (!silent && mounted) {
        AppSnackBar.showError(context, 'Could not check verification status.');
      }
    } finally {
      if (silent) {
        _isSilentPolling = false;
      } else if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _handleResendEmail() async {
    if (_resendCooldown > 0 || _isResending || _isChecking || _isSigningOut) {
      return;
    }

    setState(() => _isResending = true);
    try {
      await _authService.sendEmailVerification();
      if (!mounted) return;
      _startResendCooldown();
      final email = _authService.currentUser?.email ?? 'your inbox';
      AppSnackBar.showSuccess(context, 'Verification link sent to $email');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _handleSignOut() async {
    if (_isSigningOut || _isRedirecting) return;

    setState(() => _isSigningOut = true);
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();

    try {
      await _authService.signOut();
      if (!mounted) return;
      _goToLogin();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      AppSnackBar.showError(context, 'Could not sign out. Please try again.');
    }
  }

  void _goToLogin() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final email = _authService.currentUser?.email?.trim() ?? '';
    final canResend =
        _resendCooldown == 0 && !_isResending && !_isChecking && !_isSigningOut;
    final resendLabel = _isResending
        ? 'Sending...'
        : _resendCooldown > 0
        ? 'Resend email in ${_resendCooldown}s'
        : 'Resend verification email';

    return Scaffold(
      backgroundColor: palette.background,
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
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: palette.primary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.mark_email_unread_outlined,
                        size: 36,
                        color: palette.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Verify your email',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.headingLarge.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Tap the verification link we sent to your inbox to finish setting up your Convo account.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SENT TO',
                          style: AppTextStyles.sectionHeader.copyWith(
                            color: palette.sectionLabel,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          email.isNotEmpty ? email : 'Your email address',
                          style: AppTextStyles.settingsTitle.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          "Can't find it? Check your spam or junk folder. This screen updates automatically once verified.",
                          style: AppTextStyles.settingsSubtitle.copyWith(
                            color: palette.sectionLabel,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppPrimaryButton(
                    label: _isChecking
                        ? 'Checking...'
                        : "I've verified my email",
                    onPressed: (_isChecking || _isSigningOut)
                        ? null
                        : () => _checkVerification(silent: false),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  SizedBox(
                    height: AppSpacing.buttonHeight,
                    child: OutlinedButton(
                      onPressed: canResend ? _handleResendEmail : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.textPrimary,
                        disabledForegroundColor: palette.textMuted,
                        side: BorderSide(
                          color: canResend
                              ? palette.cardBorder
                              : palette.cardDivider,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.buttonRadius,
                          ),
                        ),
                      ),
                      child: Text(
                        resendLabel,
                        style: AppTextStyles.toggleLabel.copyWith(
                          color: canResend
                              ? palette.textPrimary
                              : palette.textMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: AppUnderlinedTextButton(
                      label: _isSigningOut
                          ? 'Signing out...'
                          : 'Use a different account',
                      color: palette.link,
                      fontSize: 13.5,
                      onPressed: _isSigningOut ? null : _handleSignOut,
                    ),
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
