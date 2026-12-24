import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/atoms/app_avatar.dart';
import '../../models/friend_entry.dart';
import '../../models/story_item.dart';

/// Molecule: bottom bar shown to the story author for opening live viewers.
class StoryViewersBar extends StatelessWidget {
  const StoryViewersBar({
    super.key,
    required this.story,
    required this.profilesMap,
    required this.onTap,
  });

  final StoryItem story;
  final Map<String, FriendPresence> profilesMap;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final viewerUids = story.nonAuthorViewerUids;
    final viewCount = viewerUids.length;
    final reactionCount = story.totalReactions;
    final previewUids = viewerUids.take(3).toList();
    final counts = story.reactionCounts;
    final topEmojis = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final label = viewCount == 0
        ? 'No views yet'
        : (viewCount == 1 ? '1 viewer' : '$viewCount viewers');

    return Material(
      color: Colors.black.withValues(alpha: 0.54),
      borderRadius: BorderRadius.circular(100),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.visibility_outlined,
                size: 18,
                color: Colors.white,
              ),
              const SizedBox(width: AppSpacing.sm),
              if (previewUids.isNotEmpty) ...[
                SizedBox(
                  width: 24.0 + (previewUids.length - 1) * 14.0,
                  height: 24,
                  child: Stack(
                    children: [
                      for (int i = 0; i < previewUids.length; i++)
                        Positioned(
                          left: i * 14.0,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black,
                                width: 1.5,
                              ),
                            ),
                            child: AppAvatar(
                              size: 21,
                              imageUrl:
                                  profilesMap[previewUids[i]]?.hasPhoto == true
                                  ? profilesMap[previewUids[i]]!.photoUrl
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (reactionCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final entry in topEmojis.take(3))
                        Text(
                          entry.key.emoji,
                          style: const TextStyle(fontSize: 12, height: 1),
                        ),
                      const SizedBox(width: 4),
                      Text(
                        '$reactionCount',
                        style: AppTextStyles.captionMuted.copyWith(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              const Icon(
                Icons.keyboard_arrow_up_rounded,
                size: 20,
                color: Colors.white70,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
