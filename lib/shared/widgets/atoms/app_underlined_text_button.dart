import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class AppUnderlinedTextButton extends StatelessWidget {
  const AppUnderlinedTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color,
    this.fontSize,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? context.palette.textPrimary;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: resolvedColor,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: AppTextStyles.textLink.copyWith(
          color: resolvedColor,
          fontSize: fontSize,
          decoration: TextDecoration.underline,
          decorationColor: resolvedColor,
          decorationThickness: 1.2,
        ),
      ),
    );
  }
}
