import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isMet ? AppColors.chipActiveBg : AppColors.chipBg,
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
              color: isMet ? AppColors.success : AppColors.chipDot,
            ),
            child: isMet
                ? const Icon(
                    Icons.check_rounded,
                    size: 9,
                    color: AppColors.textPrimary,
                  )
                : null,
          ),
          const SizedBox(width: AppSpacing.xs + 1),
          Text(
            label,
            style: AppTextStyles.chipLabel.copyWith(
              color: isMet ? AppColors.chipActiveText : AppColors.chipText,
            ),
          ),
        ],
      ),
    );
  }
}
