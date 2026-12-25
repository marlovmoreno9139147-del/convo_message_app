import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/convo_palette.dart';

const List<String> kChatReactionEmojis = [
  '❤️',
  '👍',
  '😂',
  '😮',
  '😢',
  '😠',
];

/// Shows a floating emoji reaction bar anchored near [anchorRect] and returns
/// the selected emoji (or `null` if dismissed).
Future<String?> showChatReactionPicker({
  required BuildContext context,
  required Rect anchorRect,
  required bool alignRight,
  String? selectedEmoji,
}) {
  HapticFeedback.mediumImpact();

  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss reaction picker',
    barrierColor: Colors.black.withValues(alpha: 0.24),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, _) {
      final size = MediaQuery.sizeOf(dialogContext);
      const double barHeight = 52;
      const double barWidth = 296;
      const double edgePadding = 16;

      final showAbove = anchorRect.top > barHeight + 90;
      final top = showAbove
          ? (anchorRect.top - barHeight - 8).clamp(
              edgePadding + MediaQuery.paddingOf(dialogContext).top,
              size.height - barHeight - edgePadding,
            )
          : (anchorRect.bottom + 8).clamp(
              edgePadding,
              size.height -
                  barHeight -
                  edgePadding -
                  MediaQuery.paddingOf(dialogContext).bottom,
            );

      final rawLeft = alignRight
          ? anchorRect.right - barWidth
          : anchorRect.left;
      final left = rawLeft.clamp(
        edgePadding,
        (size.width - barWidth - edgePadding).clamp(edgePadding, size.width),
      );

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );

      return Stack(
        children: [
          Positioned(
            top: top,
            left: left,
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
                    Navigator.of(dialogContext).pop(emoji);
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
