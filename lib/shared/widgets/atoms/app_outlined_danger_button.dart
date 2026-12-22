import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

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
    final palette = context.palette;

    return SizedBox(
      width: double.infinity,
      height: AppSpacing.dangerButtonHeight,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style:
            OutlinedButton.styleFrom(
              foregroundColor: palette.dangerText,
              backgroundColor: Colors.transparent,
              side: BorderSide(color: palette.dangerBorder, width: 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppSpacing.dangerButtonRadius,
                ),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.all(palette.dangerPressedBg),
            ),
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.dangerText,
                ),
              )
            : Text(
                label,
                style: AppTextStyles.dangerButtonLabel.copyWith(
                  color: palette.dangerText,
                ),
              ),
      ),
    );
  }
}
