import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/chat_theme_option.dart';

/// Renders an outgoing chat bubble surface with optional subtle, calm motion
/// effects (aurora drift, soft shimmer, ambient pulse, or twinkling starlight).
class AnimatedChatBubbleSurface extends StatefulWidget {
  const AnimatedChatBubbleSurface({
    super.key,
    required this.borderRadius,
    required this.child,
    this.effect = ChatBubbleEffect.none,
    this.color,
    this.gradient,
    this.gradientColors,
    this.border,
  });

  final BorderRadius borderRadius;
  final Widget child;
  final ChatBubbleEffect effect;
  final Color? color;
  final Gradient? gradient;
  final List<Color>? gradientColors;
  final BoxBorder? border;

  @override
  State<AnimatedChatBubbleSurface> createState() =>
      _AnimatedChatBubbleSurfaceState();
}

class _AnimatedChatBubbleSurfaceState extends State<AnimatedChatBubbleSurface>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  Duration get _durationForEffect => switch (widget.effect) {
    ChatBubbleEffect.aurora => const Duration(milliseconds: 7000),
    ChatBubbleEffect.shimmer => const Duration(milliseconds: 5500),
    ChatBubbleEffect.pulse => const Duration(milliseconds: 4500),
    ChatBubbleEffect.starlight => const Duration(milliseconds: 6000),
    ChatBubbleEffect.none => const Duration(milliseconds: 1000),
  };

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant AnimatedChatBubbleSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.effect != widget.effect) {
      _syncController();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _syncController() {
    if (!widget.effect.isAnimated) {
      _controller?.dispose();
      _controller = null;
      return;
    }

    final duration = _durationForEffect;
    if (_controller == null) {
      _controller = AnimationController(vsync: this, duration: duration)
        ..repeat();
    } else {
      _controller!.duration = duration;
      if (!_controller!.isAnimating) {
        _controller!.repeat();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (!widget.effect.isAnimated || controller == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: widget.gradient == null ? widget.color : null,
          gradient: widget.gradient,
          borderRadius: widget.borderRadius,
          border: widget.border,
        ),
        child: widget.child,
      );
    }

    final colors = widget.gradientColors;
    final hasMultiColors = colors != null && colors.length >= 2;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final t = controller.value;
            final wave = 0.5 - 0.5 * math.cos(t * 2 * math.pi);

            return Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.gradient == null && !hasMultiColors
                          ? widget.color
                          : null,
                      gradient: widget.effect == ChatBubbleEffect.aurora &&
                              hasMultiColors
                          ? LinearGradient(
                              begin: Alignment(
                                -1.2 + wave * 0.9,
                                -1.0 + wave * 0.5,
                              ),
                              end: Alignment(
                                1.2 - wave * 0.6,
                                1.0 - wave * 0.4,
                              ),
                              colors: colors,
                            )
                          : widget.gradient,
                      borderRadius: widget.borderRadius,
                      border: widget.border,
                    ),
                  ),
                ),
                if (widget.effect == ChatBubbleEffect.shimmer)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-2.2 + t * 4.4, -0.6),
                            end: Alignment(-1.1 + t * 4.4, 0.6),
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.14),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.effect == ChatBubbleEffect.pulse)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(
                              -0.35 + wave * 0.7,
                              -0.25 + wave * 0.5,
                            ),
                            radius: 0.9 + wave * 0.5,
                            colors: [
                              Colors.white.withValues(alpha: 0.06 + wave * 0.09),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.effect == ChatBubbleEffect.starlight)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _StarlightPainter(progress: t),
                      ),
                    ),
                  ),
                child!,
              ],
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _StarlightPainter extends CustomPainter {
  const _StarlightPainter({required this.progress});

  final double progress;

  static const List<(double x, double y, double r, double phase)> _stars = [
    (0.14, 0.28, 1.3, 0.00),
    (0.32, 0.72, 1.0, 0.21),
    (0.51, 0.24, 1.5, 0.43),
    (0.68, 0.65, 1.1, 0.62),
    (0.84, 0.30, 1.4, 0.78),
    (0.24, 0.52, 0.9, 0.91),
    (0.76, 0.48, 1.0, 0.35),
    (0.45, 0.80, 1.2, 0.55),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final (nx, ny, radius, phase) in _stars) {
      final twinkle =
          0.5 + 0.5 * math.sin((progress + phase) * 2 * math.pi);
      final alpha = 0.06 + twinkle * 0.32;
      paint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(size.width * nx, size.height * ny),
        radius * (0.85 + twinkle * 0.25),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarlightPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
