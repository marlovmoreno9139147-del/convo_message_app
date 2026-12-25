import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../profile/models/user_profile.dart';
import '../../../profile/services/profile_service.dart';
import '../../models/notification_item.dart';
import '../atoms/notification_timestamp.dart';
import '../atoms/notification_unread_dot.dart';
import '../molecules/notification_avatar.dart';
import '../molecules/notification_request_actions.dart';
import '../molecules/notification_rich_text.dart';

class NotificationTile extends StatefulWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onDismiss,
    this.profileService,
    this.onAcceptRequest,
    this.onDeclineRequest,
    this.isAccepting = false,
    this.isDeclining = false,
  });

  final AppNotification notification;
  final ProfileService? profileService;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  final VoidCallback? onAcceptRequest;
  final VoidCallback? onDeclineRequest;
  final bool isAccepting;
  final bool isDeclining;

  @override
  State<NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<NotificationTile> {
  String? _actorUid;
  Stream<UserProfile?>? _actorProfileStream;

  @override
  void initState() {
    super.initState();
    _syncActorStream();
  }

  @override
  void didUpdateWidget(covariant NotificationTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextUid = widget.notification.actorUid?.trim();
    if (nextUid != _actorUid ||
        oldWidget.profileService != widget.profileService) {
      _syncActorStream();
    }
  }

  void _syncActorStream() {
    final uid = widget.notification.actorUid?.trim();
    _actorUid = (uid != null && uid.isNotEmpty) ? uid : null;
    final service = widget.profileService;
    _actorProfileStream = (_actorUid != null && service != null)
        ? service.streamProfile(_actorUid!)
        : null;
  }

  bool get _showsRequestActions =>
      widget.onAcceptRequest != null &&
      widget.onDeclineRequest != null &&
      (widget.notification.type == NotificationType.friendRequest ||
          widget.notification.type == NotificationType.messageRequest);

  Widget _buildRow(BuildContext context, AppNotification resolved) {
    final palette = context.palette;
    final tileBg = resolved.isRead
        ? Colors.transparent
        : palette.primary.withValues(alpha: context.isDarkMode ? 0.06 : 0.05);

    return Dismissible(
      key: ValueKey('notif_${resolved.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => widget.onDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        color: palette.dangerPressedBg,
        child: Icon(
          Icons.delete_outline_rounded,
          color: palette.dangerText,
          size: 22,
        ),
      ),
      child: Material(
        color: tileBg,
        child: InkWell(
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NotificationAvatar(
                  type: resolved.type,
                  imageUrl: resolved.actorPhotoUrl,
                  reactionEmoji: resolved.reactionEmoji,
                  isUnread: !resolved.isRead,
                  size: 48,
                  badgeRingColor: resolved.isRead
                      ? palette.background
                      : Color.alphaBlend(tileBg, palette.background),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: NotificationRichText(
                              notification: resolved,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              NotificationTimestamp(
                                dateTime: resolved.createdAt,
                                isUnread: !resolved.isRead,
                              ),
                              if (!resolved.isRead) ...[
                                const SizedBox(height: 8),
                                const NotificationUnreadDot(),
                              ],
                            ],
                          ),
                        ],
                      ),
                      if (_showsRequestActions) ...[
                        const SizedBox(height: 10),
                        NotificationRequestActions(
                          acceptLabel: 'Accept',
                          declineLabel: 'Decline',
                          isAccepting: widget.isAccepting,
                          isDeclining: widget.isDeclining,
                          onAccept: widget.onAcceptRequest!,
                          onDecline: widget.onDeclineRequest!,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.notification;
    if (_actorProfileStream == null) {
      return _buildRow(context, base);
    }

    return StreamBuilder<UserProfile?>(
      stream: _actorProfileStream,
      builder: (context, snapshot) {
        final liveProfile = snapshot.data;
        if (liveProfile == null) {
          return _buildRow(context, base);
        }

        final livePhoto = liveProfile.hasPhoto ? liveProfile.photoUrl : null;
        final liveName = liveProfile.displayName.trim();
        final resolved = base.copyWith(
          actorName: liveName.isNotEmpty ? liveName : base.actorName,
          actorPhotoUrl: livePhoto ?? base.actorPhotoUrl,
        );

        return _buildRow(context, resolved);
      },
    );
  }
}
