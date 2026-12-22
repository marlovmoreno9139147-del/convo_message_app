import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_google_icon.dart';
import '../../../shared/widgets/atoms/app_outlined_danger_button.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/screens/login_screen.dart';
import '../../auth/services/auth_service.dart';
import '../services/profile_service.dart';
import '../widgets/delete_account_dialog.dart';
import '../widgets/profile_section_card.dart';
import '../widgets/profile_settings_tile.dart';
import '../widgets/sign_in_method_tile.dart';
import 'change_password_screen.dart';

class PasswordSecurityScreen extends StatefulWidget {
  const PasswordSecurityScreen({super.key});

  @override
  State<PasswordSecurityScreen> createState() => _PasswordSecurityScreenState();
}

class _PasswordSecurityScreenState extends State<PasswordSecurityScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  User? _user;
  String? _busyAction;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _user = _authService.currentUser;
  }

  bool get _hasPassword => _authService.hasProvider('password');
  bool get _hasGoogle => _authService.hasProvider('google.com');
  bool get _hasFacebook => _authService.hasProvider('facebook.com');
  int get _providerCount => _authService.linkedProviderIds.length;
  bool get _isBusy => _busyAction != null;

  void _refreshUser() {
    if (!mounted) return;
    setState(() => _user = _authService.currentUser);
  }

  String _formatDate(DateTime? raw, {bool includeTime = false}) {
    if (raw == null) return 'Unavailable';
    final dt = raw.toLocal();
    final date = '${_months[dt.month - 1]} ${dt.day}, ${dt.year}';
    if (!includeTime) return date;

    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    return '$date · $hour12:$minute $suffix';
  }

  Future<void> _openPasswordScreen({required bool isCreating}) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ChangePasswordScreen(isCreatingPassword: isCreating),
      ),
    );
    if (updated == true) _refreshUser();
  }

  Future<void> _handleForgotPassword() async {
    final email = _user?.email?.trim() ?? '';
    if (email.isEmpty || _isBusy) return;

    setState(() => _busyAction = 'reset');
    try {
      await _authService.sendPasswordReset(email);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Reset link sent to $email');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _handleSendVerification() async {
    if (_isBusy) return;
    setState(() => _busyAction = 'verify');
    try {
      await _authService.sendEmailVerification();
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'Verification email sent to ${_user?.email ?? 'your inbox'}.',
      );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _handleRefreshVerification() async {
    if (_isBusy) return;
    setState(() => _busyAction = 'verify');
    try {
      await _authService.reloadUser();
      _refreshUser();
      if (!mounted) return;
      final verified = _user?.emailVerified ?? false;
      if (verified) {
        AppSnackBar.showSuccess(context, 'Your email is now verified.');
      } else {
        AppSnackBar.showError(context, 'Email is not verified yet.');
      }
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not refresh status.');
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _handleLinkProvider(String providerId) async {
    if (_isBusy) return;
    setState(() => _busyAction = providerId);
    try {
      final linked = providerId == 'google.com'
          ? await _authService.linkGoogle()
          : await _authService.linkFacebook();
      if (!linked || !mounted) return;
      _refreshUser();
      final label = providerId == 'google.com' ? 'Google' : 'Facebook';
      AppSnackBar.showSuccess(context, '$label connected to your account.');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _handleUnlinkProvider(String providerId, String label) async {
    if (_isBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;

        return AlertDialog(
          backgroundColor: palette.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: BorderSide(color: palette.cardBorder),
          ),
          title: Text(
            'Unlink $label?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'You will no longer be able to sign in to this account using $label.',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Unlink',
                style: AppTextStyles.dangerButtonLabel.copyWith(
                  color: palette.dangerText,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyAction = providerId);
    try {
      await _authService.unlinkProvider(providerId);
      _refreshUser();
      if (!mounted) return;
      AppSnackBar.showSuccess(context, '$label disconnected.');
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _handleDeleteAccount() async {
    final user = _user;
    if (user == null || _isBusy) return;

    final reauthLabel = _hasGoogle ? 'Google' : 'Facebook';
    final confirmation = await DeleteAccountDialog.show(
      context,
      requiresPassword: _hasPassword,
      reauthProviderLabel: reauthLabel,
    );
    if (confirmation == null || !mounted) return;

    setState(() => _busyAction = 'delete');
    try {
      final verified = await _authService.reauthenticate(
        currentPassword: confirmation.currentPassword,
      );
      if (!verified || !mounted) return;

      await _profileService.deleteProfileData(user.uid);
      await _authService.deleteCurrentUser();

      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Your account has been deleted.');
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not delete account.');
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Widget _buildStatusPill(
    ConvoPalette palette, {
    required String label,
    required bool isPositive,
  }) {
    final color = isPositive ? palette.success : palette.dangerText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: AppTextStyles.toggleLabel.copyWith(
          fontSize: 11.5,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final user = _user;
    final email = user?.email?.trim() ?? '';
    final hasEmail = email.isNotEmpty;
    final isVerified = user?.emailVerified ?? false;
    final canUnlink = _providerCount > 1;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Password & security'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context)
                        .copyWith(overscroll: false),
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProfileSectionCard(
                            title: 'Email & Verification',
                            children: [
                              ProfileSettingsTile(
                                title: 'Email address',
                                subtitle: hasEmail
                                    ? email
                                    : 'No email attached',
                                trailing: hasEmail
                                    ? _buildStatusPill(
                                        palette,
                                        label: isVerified
                                            ? 'Verified'
                                            : 'Unverified',
                                        isPositive: isVerified,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              if (hasEmail && !isVerified)
                                ProfileSettingsTile(
                                  title: 'Verify email',
                                  subtitle:
                                      'Send a verification link to your inbox',
                                  onTap: _isBusy
                                      ? null
                                      : _handleSendVerification,
                                  trailing: _busyAction == 'verify'
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: palette.primary,
                                          ),
                                        )
                                      : IconButton(
                                          onPressed: _handleRefreshVerification,
                                          tooltip: 'Refresh status',
                                          icon: Icon(
                                            Icons.refresh_rounded,
                                            size: 20,
                                            color: palette.link,
                                          ),
                                        ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ProfileSectionCard(
                            title: 'Password',
                            children: [
                              if (_hasPassword) ...[
                                ProfileSettingsTile(
                                  title: 'Change password',
                                  subtitle: 'Update your account password',
                                  onTap: _isBusy
                                      ? null
                                      : () => _openPasswordScreen(
                                          isCreating: false,
                                        ),
                                ),
                                if (hasEmail)
                                  ProfileSettingsTile(
                                    title: 'Forgot password?',
                                    subtitle: 'Send a reset link to $email',
                                    onTap: _isBusy
                                        ? null
                                        : _handleForgotPassword,
                                    trailing: _busyAction == 'reset'
                                        ? SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: palette.primary,
                                            ),
                                          )
                                        : null,
                                  ),
                              ] else if (hasEmail)
                                ProfileSettingsTile(
                                  title: 'Set a password',
                                  subtitle: 'Add email & password login to this account',
                                  onTap: _isBusy
                                      ? null
                                      : () => _openPasswordScreen(
                                          isCreating: true,
                                        ),
                                )
                              else
                                const ProfileSettingsTile(
                                  title: 'Password sign-in',
                                  subtitle: 'Requires an email address on your account',
                                  trailing: SizedBox.shrink(),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ProfileSectionCard(
                            title: 'Sign-in Methods',
                            children: [
                              SignInMethodTile(
                                icon: Icon(
                                  Icons.email_outlined,
                                  size: 20,
                                  color: palette.textPrimary,
                                ),
                                title: 'Email & Password',
                                subtitle: _hasPassword
                                    ? (hasEmail ? email : 'Active')
                                    : 'Not set',
                                isConnected: _hasPassword,
                                isBusy: _busyAction == 'password',
                                canUnlink: canUnlink,
                                connectLabel: 'Set up',
                                onConnect: hasEmail && !_isBusy
                                    ? () =>
                                          _openPasswordScreen(isCreating: true)
                                    : null,
                                onUnlink: !_isBusy
                                    ? () => _handleUnlinkProvider(
                                        'password',
                                        'Email & Password',
                                      )
                                    : null,
                              ),
                              SignInMethodTile(
                                icon: const AppGoogleIcon(size: 20),
                                title: 'Google',
                                subtitle: _hasGoogle
                                    ? 'Linked for quick sign-in'
                                    : 'Not connected',
                                isConnected: _hasGoogle,
                                isBusy: _busyAction == 'google.com',
                                canUnlink: canUnlink,
                                onConnect: !_isBusy
                                    ? () => _handleLinkProvider('google.com')
                                    : null,
                                onUnlink: !_isBusy
                                    ? () => _handleUnlinkProvider(
                                        'google.com',
                                        'Google',
                                      )
                                    : null,
                              ),
                              SignInMethodTile(
                                icon: const Icon(
                                  Icons.facebook,
                                  size: 22,
                                  color: AppColors.facebookBg,
                                ),
                                title: 'Facebook',
                                subtitle: _hasFacebook
                                    ? 'Linked for quick sign-in'
                                    : 'Not connected',
                                isConnected: _hasFacebook,
                                isBusy: _busyAction == 'facebook.com',
                                canUnlink: canUnlink,
                                onConnect: !_isBusy
                                    ? () => _handleLinkProvider('facebook.com')
                                    : null,
                                onUnlink: !_isBusy
                                    ? () => _handleUnlinkProvider(
                                        'facebook.com',
                                        'Facebook',
                                      )
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ProfileSectionCard(
                            title: 'Account Activity',
                            children: [
                              ProfileSettingsTile(
                                title: 'Last sign-in',
                                subtitle: _formatDate(
                                  user?.metadata.lastSignInTime,
                                  includeTime: true,
                                ),
                                trailing: const SizedBox.shrink(),
                              ),
                              ProfileSettingsTile(
                                title: 'Account created',
                                subtitle: _formatDate(
                                  user?.metadata.creationTime,
                                ),
                                trailing: const SizedBox.shrink(),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppOutlinedDangerButton(
                            label: 'Delete account',
                            isLoading: _busyAction == 'delete',
                            onPressed: _isBusy ? null : _handleDeleteAccount,
                          ),
                        ],
                      ),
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
