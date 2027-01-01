import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

const List<String> kChatReactionEmojis = [
  '❤️',
  '👍',
  '😂',
  '😮',
  '😢',
  '😠',
];

enum ChatMessagePopupAction {
  copyText,
  copyLink,
  viewImage,
  openFile,
  pinMessage,
  unpinMessage,
  deleteMessage,
}

class ChatMessagePopupMenuItem {
  const ChatMessagePopupMenuItem({
    required this.action,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  });

  final ChatMessagePopupAction action;
  final String label;
  final IconData icon;
  final bool isDestructive;
}

class ChatMessagePopupResult {
  const ChatMessagePopupResult.reaction(this.emoji) : action = null;
  const ChatMessagePopupResult.action(this.action) : emoji = null;

  final String? emoji;
  final ChatMessagePopupAction? action;
}

/// Shows a floating emoji reaction bar anchored near [anchorRect] and returns
/// the selected emoji (or `null` if dismissed).
Future<String?> showChatReactionPicker({
  required BuildContext context,
  required Rect anchorRect,
  required bool alignRight,
  String? selectedEmoji,
}) async {
  final result = await showChatMessageOptionsPopup(
    context: context,
    anchorRect: anchorRect,
    alignRight: alignRight,
    selectedEmoji: selectedEmoji,
    showReactions: true,
    actions: const <ChatMessagePopupMenuItem>[],
  );
  return result?.emoji;
}

/// Shows a floating emoji reaction bar and/or popup options menu anchored
/// around [anchorRect] when a user long-presses a message bubble.
Future<ChatMessagePopupResult?> showChatMessageOptionsPopup({
  required BuildContext context,
  required Rect anchorRect,
  required bool alignRight,
  String? selectedEmoji,
  bool showReactions = true,
  List<ChatMessagePopupMenuItem> actions = const <ChatMessagePopupMenuItem>[],
  String? timestampLabel,
}) {
  if (!showReactions && actions.isEmpty) {
    return Future<ChatMessagePopupResult?>.value(null);
  }

  HapticFeedback.mediumImpact();

  return showGeneralDialog<ChatMessagePopupResult>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss message options',
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, _) {
      final size = MediaQuery.sizeOf(dialogContext);
      final padding = MediaQuery.paddingOf(dialogContext);
      const double barHeight = 52;
      const double barWidth = 296;
      const double menuWidth = 216;
      const double edgePadding = 16;
      const double gap = 8;

      final hasMenu = actions.isNotEmpty;
      final headerHeight =
          (timestampLabel != null && timestampLabel.trim().isNotEmpty)
          ? 28.0
          : 0.0;
      final menuHeight = hasMenu ? (actions.length * 44.0 + headerHeight) : 0.0;

      final minTop = padding.top + edgePadding;
      final maxBottom = size.height - padding.bottom - edgePadding;

      double? barTop;
      double? menuTop;

      if (showReactions && hasMenu) {
        final spaceBelow = maxBottom - anchorRect.bottom - gap;
        final spaceAbove = anchorRect.top - minTop - gap;

        if (spaceBelow >= menuHeight) {
          menuTop = anchorRect.bottom + gap;
          barTop = (anchorRect.top - barHeight - gap).clamp(
            minTop,
            maxBottom - barHeight,
          );
        } else if (spaceAbove >= menuHeight + barHeight + gap) {
          menuTop = anchorRect.top - menuHeight - gap;
          barTop = menuTop - barHeight - gap;
        } else {
          // Compact fallback for very tall message bubbles (e.g. tall images).
          menuTop = (maxBottom - menuHeight).clamp(minTop, maxBottom);
          barTop = (menuTop - barHeight - gap).clamp(minTop, maxBottom);
        }
      } else if (showReactions) {
        final showAbove = anchorRect.top > barHeight + 90;
        barTop = showAbove
            ? (anchorRect.top - barHeight - gap).clamp(
                minTop,
                maxBottom - barHeight,
              )
            : (anchorRect.bottom + gap).clamp(minTop, maxBottom - barHeight);
      } else if (hasMenu) {
        final showBelow = maxBottom - anchorRect.bottom - gap >= menuHeight;
        menuTop = showBelow
            ? anchorRect.bottom + gap
            : (anchorRect.top - menuHeight - gap).clamp(
                minTop,
                maxBottom - menuHeight,
              );
      }

      final barLeft = (alignRight ? anchorRect.right - barWidth : anchorRect.left)
          .clamp(
            edgePadding,
            (size.width - barWidth - edgePadding).clamp(edgePadding, size.width),
          );

      final menuLeft =
          (alignRight ? anchorRect.right - menuWidth : anchorRect.left).clamp(
            edgePadding,
            (size.width - menuWidth - edgePadding).clamp(
              edgePadding,
              size.width,
            ),
          );

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );

      return Stack(
        children: [
          if (showReactions && barTop != null)
            Positioned(
              top: barTop,
              left: barLeft,
              child: FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.78, end: 1.0).animate(curved),
                  alignment: alignRight
                      ? Alignment.bottomRight
                      : Alignment.bottomLeft,
                  child: _ReactionPickerBar(
                    selectedEmoji: selectedEmoji,
                    onSelected: (emoji) {
                      HapticFeedback.selectionClick();
                      Navigator.of(
                        dialogContext,
                      ).pop(ChatMessagePopupResult.reaction(emoji));
                    },
                  ),
                ),
              ),
            ),
          if (hasMenu && menuTop != null)
            Positioned(
              top: menuTop,
              left: menuLeft,
              width: menuWidth,
              child: FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
                  alignment: alignRight ? Alignment.topRight : Alignment.topLeft,
                  child: _MessageActionsCard(
                    actions: actions,
                    timestampLabel: timestampLabel,
                    onSelected: (action) {
                      HapticFeedback.selectionClick();
                      Navigator.of(
                        dialogContext,
                      ).pop(ChatMessagePopupResult.action(action));
                    },
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _MessageActionsCard extends StatelessWidget {
  const _MessageActionsCard({
    required this.actions,
    required this.onSelected,
    this.timestampLabel,
  });

  final List<ChatMessagePopupMenuItem> actions;
  final ValueChanged<ChatMessagePopupAction> onSelected;
  final String? timestampLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasTimestamp =
        timestampLabel != null && timestampLabel!.trim().isNotEmpty;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.cardBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasTimestamp) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Text(
                    timestampLabel!,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11,
                      color: palette.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Divider(height: 1, thickness: 1, color: palette.cardDivider),
              ],
              for (int i = 0; i < actions.length; i++) ...[
                InkWell(
                  onTap: () => onSelected(actions[i].action),
                  child: SizedBox(
                    height: 44,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Icon(
                            actions[i].icon,
                            size: 18,
                            color: actions[i].isDestructive
                                ? palette.dangerText
                                : palette.textPrimary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              actions[i].label,
                              style: AppTextStyles.settingsTitle.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: actions[i].isDestructive
                                    ? palette.dangerText
                                    : palette.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (i < actions.length - 1)
                  Divider(height: 1, thickness: 1, color: palette.cardDivider),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReactionPickerBar extends StatelessWidget {
  const _ReactionPickerBar({
    required this.selectedEmoji,
    required this.onSelected,
  });

  final String? selectedEmoji;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: palette.cardBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final emoji in kChatReactionEmojis) ...[
              _EmojiOption(
                emoji: emoji,
                isSelected: selectedEmoji == emoji,
                onTap: () => onSelected(emoji),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmojiOption extends StatelessWidget {
  const _EmojiOption({
    required this.emoji,
    required this.isSelected,
    required this.onTap,
  });

  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 44,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? palette.primary.withValues(alpha: 0.22)
              : Colors.transparent,
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: palette.primary, width: 1.2)
              : null,
        ),
        child: Text(
          emoji,
          style: const TextStyle(fontSize: 22, height: 1.0),
        ),
      ),
    );
  }
}
