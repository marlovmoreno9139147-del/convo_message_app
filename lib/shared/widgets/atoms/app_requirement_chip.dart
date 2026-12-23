import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class AppRequirementChip extends StatelessWidget {
  const AppRequirementChip({
    super.key,
    required this.label,
    required this.isMet,
  });

  final String label;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isMet
            ? palette.success.withValues(alpha: 0.14)
            : palette.searchFill,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isMet
                  ? palette.success
                  : palette.textMuted.withValues(alpha: 0.45),
            ),
            child: isMet
                ? const Icon(Icons.check_rounded, size: 9, color: Colors.white)
                : null,
          ),
          const SizedBox(width: AppSpacing.xs + 1),
          Text(
            label,
            style: AppTextStyles.chipLabel.copyWith(
              color: isMet ? palette.success : palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
