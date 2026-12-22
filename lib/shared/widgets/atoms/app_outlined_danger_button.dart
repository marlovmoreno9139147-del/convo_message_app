import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

class AppOutlinedDangerButton extends StatelessWidget {
  const AppOutlinedDangerButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.dangerButtonHeight,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: AppColors.dangerText,
              backgroundColor: Colors.transparent,
              side: const BorderSide(color: AppColors.dangerBorder, width: 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppSpacing.dangerButtonRadius,
                ),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.all(AppColors.dangerPressedBg),
            ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.dangerText,
                ),
              )
            : Text(label, style: AppTextStyles.dangerButtonLabel),
      ),
    );
  }
}
