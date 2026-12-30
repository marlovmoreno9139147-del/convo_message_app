import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/convo_palette.dart';

class AiTypingDots extends StatefulWidget {
  const AiTypingDots({
    super.key,
    this.dotSize = 6,
    this.spacing = 4,
  });

  final double dotSize;
  final double spacing;

  @override
  State<AiTypingDots> createState() => _AiTypingDotsState();
}

class _AiTypingDotsState extends State<AiTypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < 3; i++) ...[
              if (i > 0) SizedBox(width: widget.spacing),
              Builder(
                builder: (_) {
                  final phase = (_controller.value - i * 0.18) % 1.0;
                  final wave = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);
                  return Transform.translate(
                    offset: Offset(0, -wave * 3),
                    child: Opacity(
                      opacity: 0.35 + wave * 0.65,
                      child: Container(
                        width: widget.dotSize,
                        height: widget.dotSize,
                        decoration: BoxDecoration(
                          color: palette.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}
