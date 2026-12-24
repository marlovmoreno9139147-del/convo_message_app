import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/atoms/app_avatar.dart';
import '../friend_time_formatter.dart';
import 'atoms/story_icon_action.dart';

/// Molecule: author header strip at the top of `StoryViewerScreen`.
class StoryAuthorHeader extends StatelessWidget {
  const StoryAuthorHeader({
    super.key,
    required this.title,
    required this.photoUrl,
    required this.createdAt,
    this.expiresAt,
    required this.isMine,
    required this.onClose,
    this.onDelete,
    this.onMute,
  });

  final String title;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final bool isMine;
  final VoidCallback onClose;
  final VoidCallback? onDelete;
  final VoidCallback? onMute;

  @override
  Widget build(BuildContext context) {
    final timeLabel = formatRelativeTime(createdAt);
    final subtitle = isMine
        ? '$timeLabel · ${formatStoryExpiry(expiresAt)}'
        : timeLabel;

    return Row(
      children: [
        AppAvatar(
          size: 38,
          imageUrl: (photoUrl?.trim().isNotEmpty == true) ? photoUrl : null,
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
                style: AppTextStyles.settingsTitle.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.captionMuted.copyWith(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        if (isMine && onDelete != null) ...[
          StoryIconAction(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Delete story',
            backgroundColor: Colors.white.withValues(alpha: 0.14),
            onPressed: onDelete,
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (!isMine && onMute != null) ...[
          StoryIconAction(
            icon: Icons.notifications_off_outlined,
            tooltip: 'Mute stories',
            backgroundColor: Colors.white.withValues(alpha: 0.14),
            onPressed: onMute,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        StoryIconAction(
          icon: Icons.close_rounded,
          tooltip: 'Close',
          backgroundColor: Colors.white.withValues(alpha: 0.14),
          onPressed: onClose,
        ),
      ],
    );
  }
}
