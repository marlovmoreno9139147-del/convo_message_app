import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_outlined_danger_button.dart';
import '../../../shared/widgets/atoms/app_segmented_toggle.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/screens/login_screen.dart';
import '../../auth/services/auth_service.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/logout_confirm_dialog.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_section_card.dart';
import '../widgets/profile_settings_tile.dart';
import 'edit_profile_screen.dart';
import 'password_security_screen.dart';
import 'privacy_screen.dart';
import 'notification_screen.dart';
import 'help_support_screen.dart';
import 'qr_code_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  UserProfile? _latestProfile;
  User? _currentUser;
  Stream<UserProfile?>? _profileStream;

  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _currentUser = _authService.currentUser;
    final user = _currentUser;
    if (user != null) {
      _profileStream = _profileService.streamProfile(user.uid);
      _bootstrapProfile(user);
    }
  }

  Future<void> _bootstrapProfile(User user) async {
    try {
      await _profileService.ensureUserProfile(user);
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not load your profile.');
      debugPrint('Profile bootstrap error: $e');
    }
  }

  String _resolveDisplayName(User? user) {
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;

    final email = user?.email?.trim();
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Convo User';
  }

  String _resolveHandle(User? user) {
    final email = user?.email?.trim();
    if (email != null && email.contains('@')) {
      return '@${email.split('@').first.toLowerCase()}';
    }
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return '@${name.toLowerCase().replaceAll(RegExp(r'\s+'), '')}';
    }
    return '@user';
  }

  void _handleQrCodeTap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            QrCodeScreen(initialProfile: _latestProfile, initialTabIndex: 0),
      ),
    );
  }

  void _openEditProfile({bool openPhotoSheetOnStart = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditProfileScreen(
          initialProfile: _latestProfile,
          openPhotoSheetOnStart: openPhotoSheetOnStart,
        ),
      ),
    );
  }

  void _handleChangePhoto() => _openEditProfile(openPhotoSheetOnStart: true);

  void _handleEditProfile() => _openEditProfile();

  void _handlePasswordAndSecurity() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PasswordSecurityScreen()),
    );
  }

  void _handlePrivacy() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrivacyScreen(initialProfile: _latestProfile),
      ),
    );
  }

  void _handleNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(initialProfile: _latestProfile),
      ),
    );
  }

  void _handleThemeChanged(int index) {
    final next = index == 0 ? ThemeMode.light : ThemeMode.dark;
    debugPrint('Theme tapped -> $next');
    ThemeController.instance.setThemeMode(next);
  }

  void _handleHelpAndSupport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HelpSupportScreen(initialProfile: _latestProfile),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;
    final confirmed = await LogoutConfirmDialog.show(context);
    if (!confirmed || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await _authService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Failed to log out. Please try again.');
      debugPrint('Sign out error: $e');
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          AppTopBar(
            title: 'Profile',
            trailing: IconButton(
              onPressed: _handleQrCodeTap,
              tooltip: 'My QR code',
              icon: Icon(
                Icons.qr_code_rounded,
                size: 24,
                color: palette.textPrimary,
              ),
            ),
          ),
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
                        AppSpacing.xl,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          StreamBuilder<UserProfile?>(
                            stream: _profileStream,
                            builder: (context, snapshot) {
                              final profile = snapshot.data;
                              if (profile != null) {
                                _latestProfile = profile;
                              }
                              final displayName =
                                  profile?.displayName ??
                                  _resolveDisplayName(_currentUser);
                              final handle =
                                  (profile != null &&
                                      profile.username.isNotEmpty)
                                  ? profile.handle
                                  : _resolveHandle(_currentUser);
                              final photoUrl = profile != null
                                  ? (profile.hasPhoto ? profile.photoUrl : null)
                                  : _currentUser?.photoURL;

                              return ProfileHeader(
                                displayName: displayName,
                                handle: handle,
                                photoUrl: photoUrl,
                                onChangePhoto: _handleChangePhoto,
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          ProfileSectionCard(
                            title: 'Account',
                            children: [
                              ProfileSettingsTile(
                                title: 'Edit profile',
                                subtitle: 'Name, username, and photo',
                                onTap: _handleEditProfile,
                              ),
                              ProfileSettingsTile(
                                title: 'Password & security',
                                subtitle: 'Password and sign-in settings',
                                onTap: _handlePasswordAndSecurity,
                              ),
                              ProfileSettingsTile(
                                title: 'Privacy',
                                subtitle: 'Profile visibility and permissions',
                                onTap: _handlePrivacy,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          ProfileSectionCard(
                            title: 'Preferences & Support',
                            children: [
                              ProfileSettingsTile(
                                title: 'Notifications',
                                subtitle: 'Choose which alerts you receive',
                                onTap: _handleNotifications,
                              ),
                              ProfileSettingsTile(
                                title: 'Appearance',
                                subtitle: 'Choose your theme',
                                trailing: ListenableBuilder(
                                  listenable: ThemeController.instance,
                                  builder: (_, _) => AppSegmentedToggle(
                                    options: const ['Light', 'Dark'],
                                    selectedIndex:
                                        ThemeController.instance.isDark ? 1 : 0,
                                    onChanged: _handleThemeChanged,
                                  ),
                                ),
                              ),
                              ProfileSettingsTile(
                                title: 'Help & support',
                                subtitle: 'Get help with your account',
                                onTap: _handleHelpAndSupport,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          AppOutlinedDangerButton(
                            label: 'Log out',
                            isLoading: _isLoggingOut,
                            onPressed: _handleLogout,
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
