import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/convo_palette.dart';
import '../../../models/story_item.dart';

/// Atom: single tappable story reaction emoji button with selection highlight.
class StoryReactionButton extends StatelessWidget {
  const StoryReactionButton({
    super.key,
    required this.reaction,
    required this.isSelected,
    required this.onTap,
    this.isDisabled = false,
  });

  final StoryReactionType reaction;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isDisabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Tooltip(
      message: reaction.label,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '${reaction.label} reaction',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isDisabled
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? palette.primary.withValues(alpha: 0.34)
                  : Colors.white.withValues(alpha: 0.12),
              border: Border.all(
                color: isSelected
                    ? palette.primary.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.18),
                width: isSelected ? 1.8 : 1,
              ),
            ),
            child: AnimatedScale(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              scale: isSelected ? 1.18 : 1.0,
              child: Text(
                reaction.emoji,
                style: const TextStyle(fontSize: 22, height: 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
