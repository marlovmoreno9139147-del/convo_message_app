import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

class AppCircleFab extends StatelessWidget {
  const AppCircleFab({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.fabSize,
      height: AppSpacing.fabSize,
      child: Material(
        color: AppColors.primary,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Tooltip(
            message: tooltip ?? '',
            child: Center(
              child: Icon(icon, size: 30, color: AppColors.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
