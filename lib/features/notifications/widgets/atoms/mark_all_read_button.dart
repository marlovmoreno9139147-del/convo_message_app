import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';

class MarkAllReadButton extends StatelessWidget {
  const MarkAllReadButton({
    super.key,
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = enabled ? palette.link : palette.textMuted;

    return TextButton(
      onPressed: enabled ? onPressed : null,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        'Mark all as read',
        style: AppTextStyles.bodyMedium.copyWith(
          color: color,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          decoration: TextDecoration.underline,
          decorationColor: color,
        ),
      ),
    );
  }
}
