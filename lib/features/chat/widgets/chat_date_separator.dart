import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

bool isSameCalendarDay(DateTime? a, DateTime? b) {
  final left = a ?? DateTime.now();
  final right = b ?? DateTime.now();
  return left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}

String formatChatDateLabel(DateTime? dateTime) {
  final dt = dateTime ?? DateTime.now();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  final difference = today.difference(target).inDays;

  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';

  final month = _months[dt.month - 1];
  if (dt.year == now.year) return '$month ${dt.day}';
  return '$month ${dt.day}, ${dt.year}';
}

String formatMessageTime(DateTime? dateTime) {
  if (dateTime == null) return 'Sending...';
  final period = dateTime.hour >= 12 ? 'PM' : 'AM';
  final hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}

class ChatDateSeparator extends StatelessWidget {
  const ChatDateSeparator({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: palette.searchFill,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            label,
            style: AppTextStyles.captionMuted.copyWith(
              color: palette.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
