import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../models/ai_message.dart';
import '../atoms/ai_avatar.dart';
import '../atoms/ai_suggestion_chip.dart';

class AiWelcomeView extends StatelessWidget {
  const AiWelcomeView({
    super.key,
    required this.onSuggestionTap,
    this.suggestions = AiPromptSuggestion.defaults,
  });

  final ValueChanged<AiPromptSuggestion> onSuggestionTap;
  final List<AiPromptSuggestion> suggestions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AiAvatar(size: 72, showGlow: true),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Meet Convo AI',
              textAlign: TextAlign.center,
              style: AppTextStyles.headingLarge.copyWith(
                fontSize: 25,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Draft replies, brainstorm group names, or polish messages in seconds.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: palette.sectionLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.center,
              children: [
                for (final suggestion in suggestions)
                  AiSuggestionChip(
                    label: suggestion.label,
                    onTap: () => onSuggestionTap(suggestion),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
