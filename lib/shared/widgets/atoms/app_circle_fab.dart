import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/convo_palette.dart';

class AppCircleFab extends StatelessWidget {
  const AppCircleFab({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.iconTurns,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final Animation<double>? iconTurns;

  @override
  Widget build(BuildContext context) {
    Widget iconWidget = Icon(icon, size: 30, color: Colors.white);
    if (iconTurns != null) {
      iconWidget = RotationTransition(turns: iconTurns!, child: iconWidget);
    }

    return SizedBox(
      width: AppSpacing.fabSize,
      height: AppSpacing.fabSize,
      child: Material(
        color: context.palette.primary,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Tooltip(
            message: tooltip ?? '',
            child: Center(child: iconWidget),
          ),
        ),
      ),
    );
  }
}
