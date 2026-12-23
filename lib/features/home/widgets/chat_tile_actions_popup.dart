import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../chat/models/chat_preference.dart';
import '../../chat/models/chat_thread.dart';

enum ChatTileAction {
  acceptRequest,
  declineRequest,
  togglePin,
  toggleMute,
  toggleUnread,
  deleteChat,
  blockUser,
}

Future<ChatTileAction?> showChatTileActionsPopup({
  required BuildContext context,
  required ChatThread thread,
  required String currentUid,
  required ChatPreference preference,
  required String displayName,
  required String? photoUrl,
  required String previewText,
  required bool isUnread,
  Rect? anchorRect,
}) {
  HapticFeedback.mediumImpact();
  final isDark = context.isDarkMode;

  return showGeneralDialog<ChatTileAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss chat options',
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.55 : 0.30),
    transitionDuration: const Duration(milliseconds: 210),
    pageBuilder: (dialogContext, _, _) => _ChatTileActionsOverlay(
      thread: thread,
      currentUid: currentUid,
      preference: preference,
      displayName: displayName,
      photoUrl: photoUrl,
      previewText: previewText,
      isUnread: isUnread,
      anchorRect: anchorRect,
    ),
    transitionBuilder: (context, animation, _, child) {
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
        reverseCurve: Curves.easeIn,
      );
      final scale = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(scale),
          child: child,
        ),
      );
    },
  );
}

class _MenuItemData {
  const _MenuItemData({
    required this.action,
    required this.icon,
    required this.label,
    this.isDestructive = false,
  });

  final ChatTileAction action;
  final IconData icon;
  final String label;
  final bool isDestructive;
}

class _ChatTileActionsOverlay extends StatelessWidget {
  const _ChatTileActionsOverlay({
    required this.thread,
    required this.currentUid,
    required this.preference,
    required this.displayName,
    required this.photoUrl,
    required this.previewText,
    required this.isUnread,
    this.anchorRect,
  });

  final ChatThread thread;
  final String currentUid;
  final ChatPreference preference;
  final String displayName;
  final String? photoUrl;
  final String previewText;
  final bool isUnread;
  final Rect? anchorRect;

  List<_MenuItemData> _buildPrimaryItems() {
    final isIncomingRequest = thread.isIncomingRequest(currentUid);

    if (isIncomingRequest) {
      return [
        const _MenuItemData(
          action: ChatTileAction.acceptRequest,
          icon: Icons.check_circle_outline_rounded,
          label: 'Accept request',
        ),
        const _MenuItemData(
          action: ChatTileAction.declineRequest,
          icon: Icons.cancel_outlined,
          label: 'Decline request',
          isDestructive: true,
        ),
        _MenuItemData(
          action: ChatTileAction.toggleMute,
          icon: preference.isMuted
              ? Icons.notifications_active_outlined
              : Icons.notifications_off_outlined,
          label: preference.isMuted
              ? 'Unmute notifications'
              : 'Mute notifications',
        ),
      ];
    }

    return [
      _MenuItemData(
        action: ChatTileAction.togglePin,
        icon: preference.isPinned
            ? Icons.push_pin_rounded
            : Icons.push_pin_outlined,
        label: preference.isPinned ? 'Unpin chat' : 'Pin chat',
      ),
      _MenuItemData(
        action: ChatTileAction.toggleMute,
        icon: preference.isMuted
            ? Icons.notifications_active_outlined
            : Icons.notifications_off_outlined,
        label: preference.isMuted
            ? 'Unmute notifications'
            : 'Mute notifications',
      ),
      _MenuItemData(
        action: ChatTileAction.toggleUnread,
        icon: isUnread
            ? Icons.mark_chat_read_outlined
            : Icons.mark_chat_unread_outlined,
        label: isUnread ? 'Mark as read' : 'Mark as unread',
      ),
    ];
  }

  List<_MenuItemData> _buildDestructiveItems() {
    return [
      const _MenuItemData(
        action: ChatTileAction.deleteChat,
        icon: Icons.delete_outline_rounded,
        label: 'Delete chat',
        isDestructive: true,
      ),
      if (!thread.isGroup)
        _MenuItemData(
          action: ChatTileAction.blockUser,
          icon: Icons.block_rounded,
          label: 'Block $displayName',
          isDestructive: true,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final media = MediaQuery.of(context);
    final screen = media.size;
    final topSafe = media.padding.top + 12;
    final bottomSafe = screen.height - media.padding.bottom - 12;
    final maxAvailableHeight = math.max(180.0, bottomSafe - topSafe);

    final contentWidth = math.min(screen.width, 480.0);
    final horizontalPadding = AppSpacing.md;
    final cardWidth = contentWidth - (horizontalPadding * 2);
    final left = (screen.width - cardWidth) / 2;
    final menuWidth = math.min(256.0, cardWidth);

    final primaryItems = _buildPrimaryItems();
    final destructiveItems = _buildDestructiveItems();
    final estimatedTotalHeight =
        68.0 +
        10.0 +
        ((primaryItems.length + destructiveItems.length) * 48.0) +
        12.0;

    final preferredTop = anchorRect?.top ?? (screen.height * 0.25);
    final clampedTop = preferredTop
        .clamp(topSafe, math.max(topSafe, bottomSafe - estimatedTotalHeight))
        .toDouble();

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: clampedTop,
            width: cardWidth,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxAvailableHeight),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PreviewHeaderCard(
                      displayName: displayName,
                      photoUrl: photoUrl,
                      previewText: previewText,
                      isPinned: preference.isPinned,
                      isMuted: preference.isMuted,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: menuWidth,
                      decoration: BoxDecoration(
                        color: palette.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.cardBorder, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: context.isDarkMode ? 0.38 : 0.14,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Material(
                          color: Colors.transparent,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 0; i < primaryItems.length; i++) ...[
                                _PopupActionRow(
                                  item: primaryItems[i],
                                  onTap: () =>
                                      Navigator.of(context)
                                          .pop(primaryItems[i].action),
                                ),
                                if (i < primaryItems.length - 1)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: palette.cardDivider,
                                  ),
                              ],
                              Divider(
                                height: 6,
                                thickness: 6,
                                color: palette.background.withValues(
                                  alpha: context.isDarkMode ? 0.55 : 0.85,
                                ),
                              ),
                              for (
                                int i = 0;
                                i < destructiveItems.length;
                                i++
                              ) ...[
                                _PopupActionRow(
                                  item: destructiveItems[i],
                                  onTap: () =>
                                      Navigator.of(context)
                                          .pop(destructiveItems[i].action),
                                ),
                                if (i < destructiveItems.length - 1)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: palette.cardDivider,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewHeaderCard extends StatelessWidget {
  const _PreviewHeaderCard({
    required this.displayName,
    required this.photoUrl,
    required this.previewText,
    required this.isPinned,
    required this.isMuted,
  });

  final String displayName;
  final String? photoUrl;
  final String previewText;
  final bool isPinned;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: context.isDarkMode ? 0.36 : 0.12,
            ),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          AppAvatar(size: 44, imageUrl: photoUrl),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.chatTitle.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isPinned) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.push_pin_rounded,
                        size: 13,
                        color: palette.primary,
                      ),
                    ],
                    if (isMuted) ...[
                      const SizedBox(width: 5),
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 14,
                        color: palette.textMuted,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  previewText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.chatSubtitle.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PopupActionRow extends StatelessWidget {
  const _PopupActionRow({required this.item, required this.onTap});

  final _MenuItemData item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = item.isDestructive
        ? palette.dangerText
        : palette.textPrimary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(item.icon, size: 20, color: foreground),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.settingsTitle.copyWith(
                  color: foreground,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
