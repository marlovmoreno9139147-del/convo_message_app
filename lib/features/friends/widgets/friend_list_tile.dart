import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../core/utils/presence_utils.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../models/friend_entry.dart';

class FriendListTile extends StatelessWidget {
  const FriendListTile({
    super.key,
    required this.entry,
    this.presence,
    required this.onMessageTap,
    required this.onMoreTap,
  });

  final FriendEntry entry;
  final FriendPresence? presence;
  final VoidCallback onMessageTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final displayName = (presence?.displayName.trim().isNotEmpty == true)
        ? presence!.displayName
        : entry.displayName;
    final photoUrl = presence != null
        ? (presence!.hasPhoto ? presence!.photoUrl : null)
        : (entry.hasPhoto ? entry.photoUrl : null);
    final isOnline = presence?.isVisibleOnline ?? false;

    String subtitle;
    Color subtitleColor = palette.sectionLabel;
    if (isOnline) {
      subtitle = 'Active now';
      subtitleColor = palette.success;
    } else if (presence?.showOnlineStatus == true &&
        presence?.lastSeen != null) {
      subtitle = formatActiveStatus(
        isOnline: presence!.isOnline,
        showOnlineStatus: presence!.showOnlineStatus,
        lastSeen: presence!.lastSeen,
        fallback: entry.handle.isNotEmpty ? entry.handle : 'Friend',
      );
    } else if (entry.handle.isNotEmpty) {
      subtitle = entry.handle;
    } else {
      subtitle = 'Friend';
    }

    return InkWell(
      onTap: onMessageTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        child: Row(
          children: [
            AppAvatar(
              size: 46,
              imageUrl: photoUrl,
              badge: isOnline
                  ? AppStatusDot(
                      size: 13,
                      ringWidth: 2,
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
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              onPressed: onMessageTap,
              tooltip: 'Message',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 20,
                color: palette.primary,
              ),
            ),
            IconButton(
              onPressed: onMoreTap,
              tooltip: 'More options',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: palette.chevron,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
