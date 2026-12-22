import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

abstract final class PasswordRules {
  static bool hasMinLength(String password) => password.length >= 8;
  static bool hasNumber(String password) => RegExp(r'[0-9]').hasMatch(password);
  static bool hasUppercase(String password) =>
      RegExp(r'[A-Z]').hasMatch(password);

  static bool isValid(String password) =>
      hasMinLength(password) && hasNumber(password) && hasUppercase(password);
}

class PasswordRequirementChips extends StatelessWidget {
  const PasswordRequirementChips({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _RequirementChip(
          label: '8+ Characters',
          isMet: PasswordRules.hasMinLength(password),
        ),
        _RequirementChip(
          label: '1 number',
          isMet: PasswordRules.hasNumber(password),
        ),
        _RequirementChip(
          label: '1 Uppercase',
          isMet: PasswordRules.hasUppercase(password),
        ),
      ],
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({required this.label, required this.isMet});

  final String label;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isMet ? AppColors.chipActiveBg : AppColors.chipBg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isMet)
            const Icon(
              Icons.check_circle_rounded,
              size: 13,
              color: AppColors.success,
            )
          else
            Container(
              width: 11,
              height: 11,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.chipDot,
              ),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.toggleLabel.copyWith(
              fontSize: 11.5,
              color: isMet ? AppColors.chipActiveText : AppColors.chipText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
