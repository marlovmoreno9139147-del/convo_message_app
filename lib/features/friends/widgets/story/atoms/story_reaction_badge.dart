import 'package:flutter/material.dart';

import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../models/story_item.dart';

/// Atom: circular emoji reaction badge overlaid on a viewer's avatar.
class StoryReactionBadge extends StatelessWidget {
  const StoryReactionBadge({
    super.key,
    required this.reaction,
    this.size = 20,
    this.ringColor,
  });

  final StoryReactionType reaction;
  final double size;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.cardBg,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor ?? palette.cardBg, width: 1.5),
      ),
      child: Text(
        reaction.emoji,
        style: TextStyle(fontSize: size * 0.58, height: 1),
      ),
    );
  }
}

/// Atom: compact count pill for summarizing a reaction type (e.g. `❤️ 3`).
class StoryReactionCountChip extends StatelessWidget {
  const StoryReactionCountChip({
    super.key,
    required this.label,
    this.emoji,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String? emoji;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bg = isSelected
        ? palette.primary.withValues(alpha: 0.16)
        : palette.searchFill;
    final border = isSelected
        ? palette.primary.withValues(alpha: 0.5)
        : palette.cardBorder;
    final fg = isSelected ? palette.primary : palette.textSecondary;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(100),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (emoji != null) ...[
                Text(emoji!, style: const TextStyle(fontSize: 13, height: 1)),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: AppTextStyles.captionMuted.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
