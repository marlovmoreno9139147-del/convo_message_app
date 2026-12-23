import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../models/story_item.dart';
import 'friend_time_formatter.dart';

class StoryGridCard extends StatelessWidget {
  const StoryGridCard({
    super.key,
    required this.group,
    required this.onTap,
    required this.onMoreTap,
  });

  final StoryGroup group;
  final VoidCallback onTap;
  final VoidCallback onMoreTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final latest = group.latest;
    final radius = BorderRadius.circular(18);
    final labelName = group.isMine ? 'Your story' : group.authorName;

    return Material(
      color: palette.cardBg,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              latest.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  color: palette.searchFill,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.primary,
                    ),
                  ),
                );
              },
              errorBuilder: (_, _, _) => Container(
                color: palette.searchFill,
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 32,
                  color: palette.textMuted,
                ),
              ),
            ),
            // Top & bottom scrims keep avatar rings and text legible on any photo.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xC2000000),
                  ],
                  stops: [0.0, 0.25, 0.58, 1.0],
                ),
              ),
            ),
            Positioned(
              top: AppSpacing.s12,
              left: AppSpacing.s12,
              right: AppSpacing.s12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: group.hasUnseen
                          ? LinearGradient(
                              colors: [
                                palette.primary,
                                const Color(0xFF7C5CFF),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: group.hasUnseen
                          ? null
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(1.5),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black,
                      ),
                      child: AppAvatar(
                        size: 34,
                        imageUrl: group.hasAuthorPhoto
                            ? group.authorPhotoUrl
                            : null,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (group.stories.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${group.stories.length}',
                        style: AppTextStyles.captionMuted.copyWith(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              left: AppSpacing.s12,
              right: AppSpacing.xs,
              bottom: 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          labelName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.settingsTitle.copyWith(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          formatRelativeTime(latest.createdAt),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.captionMuted.copyWith(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onMoreTap,
                    tooltip: 'Story options',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
