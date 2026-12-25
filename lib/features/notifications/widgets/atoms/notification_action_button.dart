import 'package:flutter/material.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';

class NotificationActionButton extends StatelessWidget {
  const NotificationActionButton({
    super.key,
    required this.label,
    required this.isPrimary,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bgColor = isPrimary ? palette.primary : palette.filterInactiveBg;
    final fgColor = isPrimary ? Colors.white : palette.textSecondary;
    final borderColor = isPrimary ? palette.primary : palette.filterBorder;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        onTap: isLoading ? null : onPressed,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: isLoading
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: fgColor,
                  ),
                )
              : Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                    height: 1.1,
                  ),
                ),
        ),
      ),
    );
  }
}
