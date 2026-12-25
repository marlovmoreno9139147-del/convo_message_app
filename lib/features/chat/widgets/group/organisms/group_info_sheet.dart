import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../core/utils/presence_utils.dart';
import '../../../../../shared/widgets/atoms/app_avatar.dart';
import '../../../../../shared/widgets/atoms/app_status_dot.dart';
import '../../../../profile/models/user_profile.dart';
import '../../../models/chat_theme_option.dart';
import '../../../models/chat_thread.dart';

class GroupInfoSheet extends StatelessWidget {
  const GroupInfoSheet({
    super.key,
    required this.thread,
    required this.currentUid,
    required this.liveProfiles,
    required this.theme,
    required this.onChangeTheme,
  });

  final ChatThread thread;
  final String currentUid;
  final Map<String, UserProfile> liveProfiles;
  final ChatThemeOption theme;
  final VoidCallback onChangeTheme;

  static Future<void> show(
    BuildContext context, {
    required ChatThread thread,
    required String currentUid,
    required Map<String, UserProfile> liveProfiles,
    required ChatThemeOption theme,
    required VoidCallback onChangeTheme,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (_) => GroupInfoSheet(
        thread: thread,
        currentUid: currentUid,
        liveProfiles: liveProfiles,
        theme: theme,
        onChangeTheme: onChangeTheme,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final title = thread.displayTitle(currentUid);

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.s12,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.cardBorder,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (thread.hasGroupPhoto)
                      AppAvatar(size: 52, imageUrl: thread.groupPhotoUrl)
                    else
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.primary.withValues(
                            alpha: context.isDarkMode ? 0.20 : 0.14,
                          ),
                        ),
                        child: Icon(
                          Icons.groups_rounded,
                          size: 26,
                          color: palette.primary,
                        ),
                      ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.profileName.copyWith(
                              fontSize: 19,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${thread.participantIds.length} members',
                            style: AppTextStyles.settingsSubtitle.copyWith(
                              color: palette.sectionLabel,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                      onChangeTheme();
                    },
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                        border: Border.all(color: palette.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: theme.resolveSwatchGradient(palette),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Chat theme',
                                  style: AppTextStyles.settingsTitle.copyWith(
                                    fontSize: 14.5,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                Text(
                                  theme.label,
                                  style: AppTextStyles.settingsSubtitle
                                      .copyWith(color: palette.sectionLabel),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: palette.chevron,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'MEMBERS (${thread.participantIds.length})',
                  style: AppTextStyles.sectionHeader.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: thread.participantIds.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 1,
                      color: palette.cardDivider,
                    ),
                    itemBuilder: (context, index) {
                      final uid = thread.participantIds[index];
                      final live = liveProfiles[uid];
                      final info = thread.participantInfo[uid];
                      final isMe = uid == currentUid;
                      final isAdmin = thread.adminIds.contains(uid);

                      final name = live?.displayName.trim().isNotEmpty == true
                          ? live!.displayName
                          : (info?.displayName ?? 'Convo User');
                      final photoUrl = live != null
                          ? (live.hasPhoto ? live.photoUrl : null)
                          : (info?.hasPhoto == true ? info!.photoUrl : null);
                      final isOnline = live != null && live.isVisibleOnline;
                      final statusText = isMe
                          ? 'You'
                          : (live != null
                                ? formatActiveStatus(
                                    isOnline: live.isOnline,
                                    showOnlineStatus:
                                        live.privacy.showOnlineStatus,
                                    lastSeen: live.lastSeen,
                                    fallback: info?.username.isNotEmpty == true
                                        ? '@${info!.username}'
                                        : 'Member',
                                  )
                                : 'Member');

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            AppAvatar(
                              size: 40,
                              imageUrl: photoUrl,
                              badge: isOnline
                                  ? AppStatusDot(
                                      size: 11,
                                      ringColor: palette.cardBg,
                                    )
                                  : null,
                              badgeRight: 0,
                              badgeBottom: 0,
                            ),
                            const SizedBox(width: AppSpacing.s12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.chatTitle.copyWith(
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    statusText,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 12,
                                      color: isOnline
                                          ? palette.success
                                          : palette.sectionLabel,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isAdmin)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Text(
                                  'Admin',
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: palette.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
