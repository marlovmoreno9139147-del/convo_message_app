import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../models/online_user.dart';

class StoriesStrip extends StatelessWidget {
  const StoriesStrip({
    super.key,
    this.currentUserPhotoUrl,
    required this.onlineUsers,
    required this.onCreateStory,
    required this.onUserTap,
  });

  final String? currentUserPhotoUrl;
  final List<OnlineUser> onlineUsers;
  final VoidCallback onCreateStory;
  final ValueChanged<OnlineUser> onUserTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: 1 + onlineUsers.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return SizedBox(
              width: 76,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppAvatar(
                    size: AppSpacing.avatarLg,
                    imageUrl: currentUserPhotoUrl,
                    onTap: onCreateStory,
                    badge: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.badgeBg,
                        border: Border.all(
                          color: palette.background,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 14,
                        color: palette.badgeIcon,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create Story',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.storyLabel.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }

          final user = onlineUsers[index - 1];
          return SizedBox(
            width: AppSpacing.avatarLg + 4,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppAvatar(
                  size: AppSpacing.avatarLg,
                  imageUrl: user.photoUrl,
                  onTap: () => onUserTap(user),
                  badge: Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.online,
                      border: Border.all(color: palette.background, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.storyLabel.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}