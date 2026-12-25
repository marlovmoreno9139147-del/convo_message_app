import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/atoms/app_filter_chip.dart';
import '../../models/notification_filter.dart';

class NotificationFilterBar extends StatelessWidget {
  const NotificationFilterBar({
    super.key,
    required this.selectedFilter,
    required this.allCount,
    required this.unreadCount,
    required this.requestsCount,
    required this.onFilterSelected,
  });

  final NotificationFilter selectedFilter;
  final int allCount;
  final int unreadCount;
  final int requestsCount;
  final ValueChanged<NotificationFilter> onFilterSelected;

  int _countFor(NotificationFilter filter) {
    return switch (filter) {
      NotificationFilter.all => allCount,
      NotificationFilter.unread => unreadCount,
      NotificationFilter.requests => requestsCount,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (int i = 0; i < NotificationFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            AppFilterChip(
              label:
                  '${NotificationFilter.values[i].label} (${_countFor(NotificationFilter.values[i])})',
              isSelected: selectedFilter == NotificationFilter.values[i],
              onTap: () => onFilterSelected(NotificationFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}
