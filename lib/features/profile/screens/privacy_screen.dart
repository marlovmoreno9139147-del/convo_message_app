import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../models/privacy_settings.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/privacy_switch_tile.dart';
import '../widgets/profile_section_card.dart';
import '../widgets/profile_settings_tile.dart';
import 'blocked_users_screen.dart';
import 'privacy_choice_screen.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key, this.initialProfile});

  final UserProfile? initialProfile;

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  Stream<UserProfile?>? _profileStream;
  final Map<String, Object> _pendingOverrides = {};
  bool _isResettingQr = false;

  @override
  void initState() {
    super.initState();
    final uid = _authService.currentUser?.uid;
    if (uid != null) {
      _profileStream = _profileService.streamProfile(uid);
    }
  }

  PrivacySettings _resolveEffective(PrivacySettings base) {
    return PrivacySettings(
      showOnlineStatus:
          (_pendingOverrides['showOnlineStatus'] as bool?) ??
          base.showOnlineStatus,
      readReceipts:
          (_pendingOverrides['readReceipts'] as bool?) ?? base.readReceipts,
      discoverableInSearch:
          (_pendingOverrides['discoverableInSearch'] as bool?) ??
          base.discoverableInSearch,
      allowQrDiscovery:
          (_pendingOverrides['allowQrDiscovery'] as bool?) ??
          base.allowQrDiscovery,
      messageAudience: _pendingOverrides['messageAudience'] is String
          ? PrivacyAudience.fromValue(
              _pendingOverrides['messageAudience'],
              fallback: base.messageAudience,
            )
          : base.messageAudience,
      storyAudience: _pendingOverrides['storyAudience'] is String
          ? PrivacyAudience.fromValue(
              _pendingOverrides['storyAudience'],
              fallback: base.storyAudience,
            )
          : base.storyAudience,
      photoAudience: _pendingOverrides['photoAudience'] is String
          ? PrivacyAudience.fromValue(
              _pendingOverrides['photoAudience'],
              fallback: base.photoAudience,
            )
          : base.photoAudience,
      groupInviteAudience: _pendingOverrides['groupInviteAudience'] is String
          ? PrivacyAudience.fromValue(
              _pendingOverrides['groupInviteAudience'],
              fallback: base.groupInviteAudience,
            )
          : base.groupInviteAudience,
    );
  }

  Future<void> _saveSetting(String key, Object value) async {
    setState(() => _pendingOverrides[key] = value);
    try {
      await (_profileService as dynamic).updatePrivacySetting(
        key: key,
        value: value,
      );
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not save privacy setting.');
    } finally {
      if (mounted) {
        setState(() => _pendingOverrides.remove(key));
      }
    }
  }

  Future<void> _openAudienceChoice({
    required String key,
    required String title,
    required String description,
    required PrivacyAudience current,
    required List<PrivacyAudience> options,
  }) async {
    final chosen = await Navigator.of(context).push<PrivacyAudience>(
      MaterialPageRoute<PrivacyAudience>(
        builder: (_) => PrivacyChoiceScreen(
          title: title,
          description: description,
          selected: current,
          options: options,
        ),
      ),
    );
    if (chosen == null || chosen == current || !mounted) return;
    await _saveSetting(key, chosen.value);
  }

  void _openBlockedUsers() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const BlockedUsersScreen()));
  }

  Future<void> _handleResetQrCode() async {
    if (_isResettingQr) return;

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
            'Reset QR code?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'Your previously shared QR code will stop working immediately, and a new one will be generated.',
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
                'Reset',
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

    setState(() => _isResettingQr = true);
    try {
      await (_profileService as dynamic).resetQrToken();
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'QR code reset.');
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not reset QR code.');
    } finally {
      if (mounted) setState(() => _isResettingQr = false);
    }
  }

  Widget _buildAudienceTrailing(String label, ConvoPalette palette) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.settingsSubtitle.copyWith(
            color: palette.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, size: 22, color: palette.chevron),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Privacy'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: StreamBuilder<UserProfile?>(
                    stream: _profileStream,
                    initialData: widget.initialProfile,
                    builder: (context, snapshot) {
                      final base =
                          snapshot.data?.privacy ?? const PrivacySettings();
                      final privacy = _resolveEffective(base);

                      return SingleChildScrollView(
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
                              title: 'Activity & Discovery',
                              children: [
                                PrivacySwitchTile(
                                  title: 'Active status',
                                  subtitle: "Show when you're online",
                                  value: privacy.showOnlineStatus,
                                  onChanged: (val) =>
                                      _saveSetting('showOnlineStatus', val),
                                ),
                                PrivacySwitchTile(
                                  title: 'Read receipts',
                                  subtitle:
                                      "Show others when you've read messages",
                                  value: privacy.readReceipts,
                                  onChanged: (val) =>
                                      _saveSetting('readReceipts', val),
                                ),
                                PrivacySwitchTile(
                                  title: 'Search visibility',
                                  subtitle: 'Let people find you by name or @username',
                                  value: privacy.discoverableInSearch,
                                  onChanged: (val) =>
                                      _saveSetting('discoverableInSearch', val),
                                ),
                                PrivacySwitchTile(
                                  title: 'QR code discovery',
                                  subtitle: 'Allow others to add you using your QR code',
                                  value: privacy.allowQrDiscovery,
                                  onChanged: (val) =>
                                      _saveSetting('allowQrDiscovery', val),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ProfileSectionCard(
                              title: 'Who Can Interact',
                              children: [
                                ProfileSettingsTile(
                                  title: 'Message requests',
                                  subtitle: 'Who can start a chat with you',
                                  trailing: _buildAudienceTrailing(
                                    privacy.messageAudience.label,
                                    palette,
                                  ),
                                  onTap: () => _openAudienceChoice(
                                    key: 'messageAudience',
                                    title: 'Message requests',
                                    description: 'Choose who can send you new direct messages on Convo.',
                                    current: privacy.messageAudience,
                                    options: const [
                                      PrivacyAudience.everyone,
                                      PrivacyAudience.friends,
                                    ],
                                  ),
                                ),
                                ProfileSettingsTile(
                                  title: 'Story visibility',
                                  subtitle: 'Who can view your stories',
                                  trailing: _buildAudienceTrailing(
                                    privacy.storyAudience.label,
                                    palette,
                                  ),
                                  onTap: () => _openAudienceChoice(
                                    key: 'storyAudience',
                                    title: 'Story visibility',
                                    description:
                                        'Choose who can view stories you post.',
                                    current: privacy.storyAudience,
                                    options: PrivacyAudience.values,
                                  ),
                                ),
                                ProfileSettingsTile(
                                  title: 'Profile photo',
                                  subtitle: 'Who can see your profile picture',
                                  trailing: _buildAudienceTrailing(
                                    privacy.photoAudience.label,
                                    palette,
                                  ),
                                  onTap: () => _openAudienceChoice(
                                    key: 'photoAudience',
                                    title: 'Profile photo',
                                    description: 'Choose who can see your profile photo.',
                                    current: privacy.photoAudience,
                                    options: PrivacyAudience.values,
                                  ),
                                ),
                                ProfileSettingsTile(
                                  title: 'Group invites',
                                  subtitle: 'Who can add you to group chats',
                                  trailing: _buildAudienceTrailing(
                                    privacy.groupInviteAudience.label,
                                    palette,
                                  ),
                                  onTap: () => _openAudienceChoice(
                                    key: 'groupInviteAudience',
                                    title: 'Group invites',
                                    description: 'Choose who can add you directly to group chats.',
                                    current: privacy.groupInviteAudience,
                                    options: PrivacyAudience.values,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ProfileSectionCard(
                              title: 'Blocking & QR Code',
                              children: [
                                ProfileSettingsTile(
                                  title: 'Blocked users',
                                  subtitle: 'Manage people you have blocked',
                                  onTap: _openBlockedUsers,
                                ),
                                ProfileSettingsTile(
                                  title: 'Reset QR code',
                                  subtitle: 'Invalidate your old QR code and generate a new one',
                                  onTap: _isResettingQr
                                      ? null
                                      : _handleResetQrCode,
                                  trailing: _isResettingQr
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
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: palette.cardBg,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.cardRadius,
                                ),
                                border: Border.all(color: palette.cardDivider),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: palette.sectionLabel,
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Text(
                                      'Your choices are saved immediately to your account and will be applied automatically across Chats, Stories, Search, and Friends.',
                                      style: AppTextStyles.settingsSubtitle
                                          .copyWith(
                                            color: palette.sectionLabel,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
