import 'package:flutter/material.dart';

class VoiceWaveformBar extends StatelessWidget {
  const VoiceWaveformBar({
    super.key,
    required this.samples,
    required this.activeColor,
    required this.inactiveColor,
    this.progress = 0.0,
    this.height = 28,
    this.barWidth = 3,
    this.spacing = 2.5,
    this.onSeek,
  });

  final List<double> samples;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;
  final double height;
  final double barWidth;
  final double spacing;
  final ValueChanged<double>? onSeek;

  static const List<double> _fallbackSamples = <double>[
    0.25,
    0.45,
    0.72,
    0.55,
    0.88,
    0.40,
    0.62,
    0.94,
    0.58,
    0.35,
    0.76,
    0.68,
    0.48,
    0.85,
    0.38,
    0.60,
    0.90,
    0.52,
    0.42,
    0.70,
    0.30,
    0.55,
    0.40,
    0.25,
  ];

  void _emitSeek(double localX, double totalWidth) {
    final handler = onSeek;
    if (handler == null || totalWidth <= 0) return;
    handler((localX / totalWidth).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final resolvedSamples = samples.isNotEmpty ? samples : _fallbackSamples;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 140.0;
        final unit = barWidth + spacing;
        final barCount = (maxWidth / unit).floor().clamp(8, 40);

        final bars = List<double>.generate(barCount, (i) {
          final index = ((i / barCount) * resolvedSamples.length).floor().clamp(
            0,
            resolvedSamples.length - 1,
          );
          return resolvedSamples[index].clamp(0.12, 1.0);
        });

        final content = SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (int i = 0; i < bars.length; i++)
                Container(
                  width: barWidth,
                  height: (height * bars[i]).clamp(4.0, height),
                  decoration: BoxDecoration(
                    color: (i / bars.length) <= progress
                        ? activeColor
                        : inactiveColor,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
            ],
          ),
        );

        if (onSeek == null) return content;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _emitSeek(details.localPosition.dx, maxWidth),
          onHorizontalDragUpdate: (details) =>
              _emitSeek(details.localPosition.dx, maxWidth),
          child: content,
        );
      },
    );
  }
}
