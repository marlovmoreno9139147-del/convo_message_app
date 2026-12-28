import 'package:flutter/material.dart';

import '../../../../../core/theme/convo_palette.dart';

class AttachmentProgressRing extends StatelessWidget {
  const AttachmentProgressRing({
    super.key,
    this.isFailed = false,
    this.size = 34,
    this.strokeWidth = 2.5,
    this.color,
    this.backgroundColor,
  });

  final bool isFailed;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.black.withValues(alpha: 0.52),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: isFailed
            ? Icon(
                Icons.refresh_rounded,
                size: size * 0.55,
                color: palette.dangerText,
              )
            : SizedBox(
                width: size * 0.5,
                height: size * 0.5,
                child: CircularProgressIndicator(
                  strokeWidth: strokeWidth,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    color ?? Colors.white,
                  ),
                ),
              ),
      ),
    );
  }
}
