import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/story_item.dart';
import 'atoms/story_reaction_button.dart';

/// Molecule: bottom reaction bar letting viewers react to a story with
/// Love, Like, Laugh, Sad, or Angry (tap again to remove reaction).
class StoryReactionBar extends StatelessWidget {
  const StoryReactionBar({
    super.key,
    required this.selectedReaction,
    required this.onReactionSelected,
    this.isBusy = false,
  });

  final StoryReactionType? selectedReaction;
  final ValueChanged<StoryReactionType> onReactionSelected;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selectedReaction != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.56),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Text(
              'You reacted ${selectedReaction!.emoji} ${selectedReaction!.label}',
              style: AppTextStyles.captionMuted.copyWith(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.52),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final reaction in StoryReactionType.values)
                StoryReactionButton(
                  reaction: reaction,
                  isSelected: selectedReaction == reaction,
                  isDisabled: isBusy,
                  onTap: () => onReactionSelected(reaction),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
