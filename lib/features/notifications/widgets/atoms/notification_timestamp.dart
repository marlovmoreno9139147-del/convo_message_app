import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../friends/widgets/friend_time_formatter.dart';

class NotificationTimestamp extends StatelessWidget {
  const NotificationTimestamp({
    super.key,
    required this.dateTime,
    this.isUnread = false,
  });

  final DateTime dateTime;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Text(
      formatRelativeTime(dateTime),
      style: AppTextStyles.chatTime.copyWith(
        fontSize: 11.5,
        color: isUnread ? palette.textSecondary : palette.textMuted,
        fontWeight: isUnread ? FontWeight.w500 : FontWeight.w400,
      ),
    );
  }
}
