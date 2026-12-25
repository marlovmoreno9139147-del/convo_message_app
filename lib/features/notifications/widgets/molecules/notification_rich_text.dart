import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../models/notification_item.dart';

class NotificationRichText extends StatelessWidget {
  const NotificationRichText({
    super.key,
    required this.notification,
  });

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final baseStyle = AppTextStyles.bodyMedium.copyWith(
      fontSize: 13.5,
      height: 1.4,
      color: notification.isRead ? palette.sectionLabel : palette.textSecondary,
    );
    final strongStyle = baseStyle.copyWith(
      fontWeight: FontWeight.w700,
      color: notification.isRead ? palette.textSecondary : palette.textPrimary,
    );

    final target = notification.targetName?.trim();
    final preview = notification.previewText?.trim();
    final hasTarget = target != null && target.isNotEmpty;
    final hasPreview = preview != null && preview.isNotEmpty;

    return RichText(
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: notification.actorName, style: strongStyle),
          TextSpan(text: ' ${notification.actionText}'),
          if (hasTarget) ...[
            const TextSpan(text: ' '),
            TextSpan(text: target, style: strongStyle),
          ],
          if (hasPreview) ...[
            TextSpan(text: hasTarget ? ': ' : ' '),
            TextSpan(text: preview),
          ],
        ],
      ),
    );
  }
}
