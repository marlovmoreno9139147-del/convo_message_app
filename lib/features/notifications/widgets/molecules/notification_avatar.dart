import 'package:flutter/material.dart';

import '../../../../core/theme/convo_palette.dart';
import '../../../../shared/widgets/atoms/app_avatar.dart';
import '../../models/notification_item.dart';
import '../atoms/notification_badge_icon.dart';

class NotificationAvatar extends StatelessWidget {
  const NotificationAvatar({
    super.key,
    required this.type,
    this.imageUrl,
    this.reactionEmoji,
    this.isUnread = false,
    this.size = 48,
    this.badgeRingColor,
  });

  final NotificationType type;
  final String? imageUrl;
  final String? reactionEmoji;
  final bool isUnread;
  final double size;
  final Color? badgeRingColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final showStoryRing = type == NotificationType.storyPost && isUnread;

    final avatar = AppAvatar(
      size: showStoryRing ? size - 6 : size,
      imageUrl: imageUrl,
      badge: NotificationBadgeIcon(
        type: type,
        reactionEmoji: reactionEmoji,
        ringColor: badgeRingColor ?? palette.background,
        size: 20,
      ),
      badgeRight: showStoryRing ? -4 : -2,
      badgeBottom: showStoryRing ? -4 : -2,
    );

    if (!showStoryRing) return avatar;

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: badgeRingColor ?? palette.background,
        ),
        child: avatar,
      ),
    );
  }
}
