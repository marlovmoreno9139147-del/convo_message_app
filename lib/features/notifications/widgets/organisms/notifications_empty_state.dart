import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../models/notification_filter.dart';

class NotificationsEmptyState extends StatelessWidget {
  const NotificationsEmptyState({
    super.key,
    required this.filter,
  });

  final NotificationFilter filter;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final (IconData icon, String title, String subtitle) = switch (filter) {
      NotificationFilter.all => (
        Icons.notifications_none_rounded,
        'No notifications yet',
        'Mentions, story posts, reactions, and friend reminders will show up here.',
      ),
      NotificationFilter.unread => (
        Icons.done_all_rounded,
        "You're all caught up",
        'No unread notifications right now.',
      ),
      NotificationFilter.requests => (
        Icons.person_add_disabled_outlined,
        'No pending requests',
        'Friend requests, message requests, and group invites will appear here.',
      ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        100,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: palette.cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: palette.cardBorder),
              ),
              child: Icon(icon, size: 30, color: palette.textMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.emptyTitle.copyWith(
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.emptySubtitle.copyWith(
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
