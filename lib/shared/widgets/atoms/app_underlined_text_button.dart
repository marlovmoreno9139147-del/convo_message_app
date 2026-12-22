import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class AppUnderlinedTextButton extends StatelessWidget {
  const AppUnderlinedTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.textPrimary,
    this.fontSize,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: AppTextStyles.textLink.copyWith(
          color: color,
          fontSize: fontSize,
          decoration: TextDecoration.underline,
          decorationColor: color,
          decorationThickness: 1.2,
        ),
      ),
    );
  }
}