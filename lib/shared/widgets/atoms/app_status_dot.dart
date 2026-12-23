import 'package:flutter/material.dart';

import '../../../core/theme/convo_palette.dart';

class AppStatusDot extends StatelessWidget {
  const AppStatusDot({
    super.key,
    this.size = 13,
    this.ringWidth = 2,
    this.ringColor,
    this.color,
  });

  final double size;
  final double ringWidth;
  final Color? ringColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? palette.success,
        border: Border.all(
          color: ringColor ?? palette.background,
          width: ringWidth,
        ),
      ),
    );
  }
}
