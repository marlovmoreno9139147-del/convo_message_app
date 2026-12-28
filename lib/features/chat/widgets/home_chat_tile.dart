import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../chat/models/chat_thread.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../models/message_attachment.dart';

const List<String> _shortMonths = [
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

String formatChatListTime(DateTime? dateTime) {
  if (dateTime == null) return '';

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dateTime.year, dateTime.month, dateTime.day);
  final diffDays = today.difference(target).inDays;

  if (diffDays == 0) {
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    final hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }
  if (diffDays == 1) return 'Yesterday';
  if (dateTime.year == now.year) {
    return '${_shortMonths[dateTime.month - 1]} ${dateTime.day}';
  }

  final yy = (dateTime.year % 100).toString().padLeft(2, '0');
  return '${dateTime.month}/${dateTime.day}/$yy';
}

class HomeChatTile extends StatefulWidget {
  const HomeChatTile({
    super.key,
    required this.thread,
    required this.currentUid,
    required this.profileService,
    required this.onTap,
  });

  static const double avatarSize = 52;

  final ChatThread thread;
  final String currentUid;
  final ProfileService profileService;
  final ValueChanged<UserProfile?> onTap;

  @override
  State<HomeChatTile> createState() => _HomeChatTileState();
}

class _HomeChatTileState extends State<HomeChatTile> {
  String? _peerUid;
  Stream<UserProfile?>? _peerProfileStream;

  @override
  void initState() {
    super.initState();
    _syncPeerStream();
  }

  @override
  void didUpdateWidget(covariant HomeChatTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextPeerUid = widget.thread.otherParticipantUid(widget.currentUid);
    if (nextPeerUid != _peerUid ||
        oldWidget.profileService != widget.profileService) {
      _syncPeerStream();
    }
  }

  void _syncPeerStream() {
    _peerUid = widget.thread.otherParticipantUid(widget.currentUid);
    _peerProfileStream = _peerUid != null
        ? widget.profileService.streamProfile(_peerUid!)
        : null;
  }

  String _buildPreviewText({
    required ChatThread thread,
    required String currentUid,
    required bool isIncomingRequest,
    required bool isOutgoingRequest,
  }) {
    if (thread.requestStatus == ChatRequestStatus.declined) {
      return thread.isDeclinedBy(currentUid)
          ? 'You declined this message request'
          : 'Message request declined';
    }

    if (thread.lastMessageText.isEmpty) {
      return 'Say hi to start chatting';
    }

    final sentByMe = thread.lastMessageSenderId == currentUid;
    if (isOutgoingRequest) {
      return 'You: ${thread.lastMessageText}';
    }
    if (isIncomingRequest) {
      return thread.lastMessageText;
    }
    return sentByMe ? 'You: ${thread.lastMessageText}' : thread.lastMessageText;
  }

  IconData? _previewIconFor(ChatThread thread, bool isDeclined) {
    if (isDeclined || thread.lastMessageText.isEmpty) return null;
    return switch (thread.parsedLastMessageType) {
      ChatMessageType.image => Icons.photo_outlined,
      ChatMessageType.voice => Icons.mic_none_rounded,
      ChatMessageType.file => Icons.attach_file_rounded,
      ChatMessageType.link => Icons.link_rounded,
      ChatMessageType.text => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final thread = widget.thread;
    final currentUid = widget.currentUid;
    final fallbackInfo = thread.peerInfo(currentUid);

    return StreamBuilder<UserProfile?>(
      stream: _peerProfileStream,
      builder: (context, snapshot) {
        final livePeer = snapshot.data;
        final peerUid = thread.otherParticipantUid(currentUid);
        final nickname = peerUid != null ? thread.nicknameFor(peerUid) : null;
        final fallbackName = fallbackInfo?.displayName.trim() ?? '';
        final displayName =
            nickname ??
            (livePeer?.displayName.trim().isNotEmpty == true
                ? livePeer!.displayName
                : (fallbackName.isNotEmpty ? fallbackName : 'Convo User'));
        final photoUrl = livePeer != null
            ? (livePeer.hasPhoto ? livePeer.photoUrl : null)
            : (fallbackInfo?.hasPhoto == true ? fallbackInfo!.photoUrl : null);
        final showOnline = livePeer != null && livePeer.isVisibleOnline;

        final unreadCount = thread.unreadCountFor(currentUid);
        final isIncomingRequest = thread.isIncomingRequest(currentUid);
        final isOutgoingRequest = thread.isOutgoingRequest(currentUid);
        final isDeclined = thread.requestStatus == ChatRequestStatus.declined;
        final isHighlighted =
            (unreadCount > 0 || isIncomingRequest) && !isDeclined;

        final timeLabel = formatChatListTime(
          thread.lastMessageAt ?? thread.updatedAt,
        );
        final preview = _buildPreviewText(
          thread: thread,
          currentUid: currentUid,
          isIncomingRequest: isIncomingRequest,
          isOutgoingRequest: isOutgoingRequest,
        );
        final previewIcon = _previewIconFor(thread, isDeclined);

        return InkWell(
          onTap: () => widget.onTap(livePeer),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 10,
            ),
            child: Row(
              children: [
                AppAvatar(
                  size: HomeChatTile.avatarSize,
                  imageUrl: photoUrl,
                  badge: showOnline
                      ? AppStatusDot(ringColor: palette.background)
                      : null,
                  badgeRight: 0,
                  badgeBottom: 0,
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.settingsTitle.copyWith(
                                color: palette.textPrimary,
                                fontWeight: isHighlighted
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (timeLabel.isNotEmpty) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              timeLabel,
                              style: AppTextStyles.captionMuted.copyWith(
                                color: isHighlighted
                                    ? palette.primary
                                    : palette.textMuted,
                                fontSize: 11.5,
                                fontWeight: isHighlighted
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (previewIcon != null) ...[
                            Icon(
                              previewIcon,
                              size: 14,
                              color: isHighlighted
                                  ? palette.textPrimary
                                  : palette.sectionLabel,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.settingsSubtitle.copyWith(
                                color: isDeclined
                                    ? palette.textMuted
                                    : isHighlighted
                                    ? palette.textPrimary
                                    : palette.sectionLabel,
                                fontWeight: isHighlighted
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontStyle: isDeclined
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                              ),
                            ),
                          ),
                          if (isIncomingRequest) ...[
                            const SizedBox(width: AppSpacing.sm),
                            _StatusPill(
                              label: 'Request',
                              backgroundColor: palette.primary.withValues(
                                alpha: 0.16,
                              ),
                              textColor: palette.primary,
                            ),
                          ] else if (isOutgoingRequest) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Icon(
                              Icons.hourglass_top_rounded,
                              size: 14,
                              color: palette.textMuted,
                            ),
                          ],
                          if (unreadCount > 0 && !isDeclined) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              constraints: const BoxConstraints(
                                minWidth: 20,
                                minHeight: 20,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: palette.primary,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Center(
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: AppTextStyles.captionMuted.copyWith(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: AppTextStyles.captionMuted.copyWith(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}
