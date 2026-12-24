import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../../shared/widgets/atoms/app_avatar.dart';
import '../../models/story_item.dart';
import '../friend_time_formatter.dart';
import 'atoms/story_reaction_badge.dart';

/// Molecule: single viewer row inside the author's story viewers sheet.
class StoryViewerRow extends StatelessWidget {
  const StoryViewerRow({super.key, required this.entry});

  final StoryViewerEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final subtitleParts = <String>[
      if (entry.handle.isNotEmpty) entry.handle,
      if (entry.viewedAt != null)
        'Viewed ${formatRelativeTime(entry.viewedAt)}',
    ];
    final subtitle = subtitleParts.isNotEmpty
        ? subtitleParts.join(' · ')
        : 'Viewed your story';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 10,
      ),
      child: Row(
        children: [
          AppAvatar(
            size: 46,
            imageUrl: entry.hasPhoto ? entry.photoUrl : null,
            badge: entry.reaction != null
                ? StoryReactionBadge(
                    reaction: entry.reaction!,
                    size: 20,
                    ringColor: palette.cardBg,
                  )
                : null,
            badgeRight: -2,
            badgeBottom: -2,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.chatTitle.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.chatSubtitle.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
              ],
            ),
          ),
          if (entry.reaction != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: palette.searchFill,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: palette.cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    entry.reaction!.emoji,
                    style: const TextStyle(fontSize: 13, height: 1),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    entry.reaction!.label,
                    style: AppTextStyles.captionMuted.copyWith(
                      color: palette.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
