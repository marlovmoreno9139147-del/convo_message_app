import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? palette.filterActiveBg
                : palette.filterInactiveBg,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: isSelected ? palette.primary : palette.filterBorder,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.filterChipLabel.copyWith(
              color: palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
