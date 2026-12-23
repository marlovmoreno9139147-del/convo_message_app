import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../models/notification_settings.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../widgets/privacy_switch_tile.dart';
import '../widgets/profile_section_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.initialProfile});

  final UserProfile? initialProfile;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  Stream<UserProfile?>? _profileStream;
  final Map<String, bool> _pendingOverrides = {};

  @override
  void initState() {
    super.initState();
    final uid = _authService.currentUser?.uid;
    if (uid != null) {
      _profileStream = _profileService.streamProfile(uid);
    }
  }

  NotificationSettings _resolveEffective(NotificationSettings base) {
    return base.copyWith(
      enabled: _pendingOverrides['enabled'],
      messages: _pendingOverrides['messages'],
      groupMessages: _pendingOverrides['groupMessages'],
      friendRequests: _pendingOverrides['friendRequests'],
      stories: _pendingOverrides['stories'],
      showPreviews: _pendingOverrides['showPreviews'],
      sound: _pendingOverrides['sound'],
      vibration: _pendingOverrides['vibration'],
    );
  }

  Future<void> _saveSetting(String key, bool value) async {
    setState(() => _pendingOverrides[key] = value);
    try {
      await _profileService.updateNotificationSetting(key: key, value: value);
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not save notification setting.');
    } finally {
      if (mounted) {
        setState(() => _pendingOverrides.remove(key));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Notifications'),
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
                          snapshot.data?.notifications ??
                          const NotificationSettings();
                      final notifications = _resolveEffective(base);
                      final subEnabled = notifications.enabled;

                      ValueChanged<bool>? toggleFor(String key) =>
                          subEnabled ? (val) => _saveSetting(key, val) : null;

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
                              title: 'General',
                              children: [
                                PrivacySwitchTile(
                                  title: 'Allow notifications',
                                  subtitle: 'Pause or resume all Convo alerts at once',
                                  value: notifications.enabled,
                                  onChanged: (val) =>
                                      _saveSetting('enabled', val),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AnimatedOpacity(
                              opacity: subEnabled ? 1.0 : 0.45,
                              duration: const Duration(milliseconds: 180),
                              child: ProfileSectionCard(
                                title: 'Alerts',
                                children: [
                                  PrivacySwitchTile(
                                    title: 'Direct messages',
                                    subtitle: 'New 1-on-1 chat messages',
                                    value: notifications.messages,
                                    onChanged: toggleFor('messages'),
                                  ),
                                  PrivacySwitchTile(
                                    title: 'Group chats',
                                    subtitle:
                                        'New messages in group conversations',
                                    value: notifications.groupMessages,
                                    onChanged: toggleFor('groupMessages'),
                                  ),
                                  PrivacySwitchTile(
                                    title: 'Friend requests',
                                    subtitle:
                                        'New requests and accepted invites',
                                    value: notifications.friendRequests,
                                    onChanged: toggleFor('friendRequests'),
                                  ),
                                  PrivacySwitchTile(
                                    title: 'Stories',
                                    subtitle: 'When friends post a new story',
                                    value: notifications.stories,
                                    onChanged: toggleFor('stories'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AnimatedOpacity(
                              opacity: subEnabled ? 1.0 : 0.45,
                              duration: const Duration(milliseconds: 180),
                              child: ProfileSectionCard(
                                title: 'Display & Sound',
                                children: [
                                  PrivacySwitchTile(
                                    title: 'Message previews',
                                    subtitle: 'Show sender name and message text in alerts',
                                    value: notifications.showPreviews,
                                    onChanged: toggleFor('showPreviews'),
                                  ),
                                  PrivacySwitchTile(
                                    title: 'Sound',
                                    subtitle: 'Play a tone for incoming alerts',
                                    value: notifications.sound,
                                    onChanged: toggleFor('sound'),
                                  ),
                                  PrivacySwitchTile(
                                    title: 'Vibration',
                                    subtitle: 'Vibrate for incoming alerts',
                                    value: notifications.vibration,
                                    onChanged: toggleFor('vibration'),
                                  ),
                                ],
                              ),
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
                                      'Your preferences are saved immediately to your account and will apply automatically once push and in-app alerts are connected.',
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
