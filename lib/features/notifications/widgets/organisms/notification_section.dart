import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../profile/services/profile_service.dart';
import '../../models/notification_group.dart';
import '../../models/notification_item.dart';
import '../atoms/notification_section_title.dart';
import 'notification_tile.dart';

class NotificationSection extends StatelessWidget {
  const NotificationSection({
    super.key,
    required this.group,
    required this.onNotificationTap,
    required this.onNotificationDismiss,
    required this.onAcceptRequest,
    required this.onDeclineRequest,
    required this.busyAcceptIds,
    required this.busyDeclineIds,
    this.profileService,
  });

  final NotificationGroup group;
  final ProfileService? profileService;
  final ValueChanged<AppNotification> onNotificationTap;
  final ValueChanged<AppNotification> onNotificationDismiss;
  final ValueChanged<AppNotification> onAcceptRequest;
  final ValueChanged<AppNotification> onDeclineRequest;
  final Set<String> busyAcceptIds;
  final Set<String> busyDeclineIds;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NotificationSectionTitle(title: group.title),
        for (int i = 0; i < group.items.length; i++) ...[
          NotificationTile(
            notification: group.items[i],
            profileService: profileService,
            onTap: () => onNotificationTap(group.items[i]),
            onDismiss: () => onNotificationDismiss(group.items[i]),
            onAcceptRequest: group.items[i].isRequest &&
                    (group.items[i].friendRequest != null ||
                        group.items[i].chatThread != null)
                ? () => onAcceptRequest(group.items[i])
                : null,
            onDeclineRequest: group.items[i].isRequest &&
                    (group.items[i].friendRequest != null ||
                        group.items[i].chatThread != null)
                ? () => onDeclineRequest(group.items[i])
                : null,
            isAccepting: busyAcceptIds.contains(group.items[i].id),
            isDeclining: busyDeclineIds.contains(group.items[i].id),
          ),
          if (i < group.items.length - 1)
            Divider(
              height: 1,
              thickness: 1,
              indent: AppSpacing.lg,
              endIndent: AppSpacing.lg,
              color: palette.cardDivider,
            ),
        ],
      ],
    );
  }
}
