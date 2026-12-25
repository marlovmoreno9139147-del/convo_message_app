import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../home/widgets/home_header.dart';
import '../../models/notification_filter.dart';
import '../atoms/mark_all_read_button.dart';
import '../molecules/notification_filter_bar.dart';

class NotificationsHeader extends StatelessWidget {
  const NotificationsHeader({
    super.key,
    required this.profilePhotoUrl,
    required this.onProfileTap,
    required this.selectedFilter,
    required this.allCount,
    required this.unreadCount,
    required this.requestsCount,
    required this.onFilterSelected,
    required this.onMarkAllRead,
  });

  final String? profilePhotoUrl;
  final VoidCallback onProfileTap;
  final NotificationFilter selectedFilter;
  final int allCount;
  final int unreadCount;
  final int requestsCount;
  final ValueChanged<NotificationFilter> onFilterSelected;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: HomeHeader(
            profilePhotoUrl: profilePhotoUrl,
            onProfileTap: onProfileTap,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Notifications',
                  style: AppTextStyles.headingLarge.copyWith(
                    fontSize: 26,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              MarkAllReadButton(
                enabled: unreadCount > 0,
                onPressed: onMarkAllRead,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        NotificationFilterBar(
          selectedFilter: selectedFilter,
          allCount: allCount,
          unreadCount: unreadCount,
          requestsCount: requestsCount,
          onFilterSelected: onFilterSelected,
        ),
      ],
    );
  }
}
