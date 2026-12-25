import 'package:flutter/material.dart';

import '../../../../core/theme/convo_palette.dart';
import '../../models/notification_item.dart';

class NotificationBadgeIcon extends StatelessWidget {
  const NotificationBadgeIcon({
    super.key,
    required this.type,
    this.reactionEmoji,
    this.ringColor,
    this.size = 20,
  });

  final NotificationType type;
  final String? reactionEmoji;
  final Color? ringColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = ringColor ?? palette.background;

    final (IconData icon, Color bgColor) = switch (type) {
      NotificationType.mention => (
        Icons.alternate_email_rounded,
        const Color(0xFF3B82F6),
      ),
      NotificationType.storyPost => (
        Icons.auto_stories_rounded,
        const Color(0xFF8B5CF6),
      ),
      NotificationType.reaction => (
        Icons.favorite_rounded,
        const Color(0xFFEC4899),
      ),
      NotificationType.friendRequest => (
        Icons.person_add_alt_1_rounded,
        const Color(0xFF10B981),
      ),
      NotificationType.friendAccepted => (
        Icons.how_to_reg_rounded,
        const Color(0xFF14B8A6),
      ),
      NotificationType.messageRequest => (
        Icons.mark_chat_unread_rounded,
        const Color(0xFF6366F1),
      ),
      NotificationType.groupInvite => (
        Icons.groups_rounded,
        const Color(0xFF0EA5E9),
      ),
      NotificationType.unreadReminder => (
        Icons.sms_rounded,
        const Color(0xFF2563EB),
      ),
      NotificationType.birthdayReminder => (
        Icons.cake_rounded,
        const Color(0xFFF59E0B),
      ),
      NotificationType.securityAlert => (
        Icons.shield_outlined,
        const Color(0xFFEF4444),
      ),
    };

    final showEmoji =
        type == NotificationType.reaction &&
        reactionEmoji != null &&
        reactionEmoji!.trim().isNotEmpty;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: showEmoji ? palette.cardBg : bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.8),
      ),
      child: showEmoji
          ? Text(
              reactionEmoji!,
              style: TextStyle(fontSize: size * 0.56, height: 1),
            )
          : Icon(icon, size: size * 0.56, color: Colors.white),
    );
  }
}
