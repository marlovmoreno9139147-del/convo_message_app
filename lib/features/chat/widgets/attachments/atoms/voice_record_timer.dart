import 'package:convo/core/theme/app_text_styles.dart';
import 'package:convo/core/theme/convo_palette.dart';
import 'package:flutter/material.dart';

class VoiceRecordTimer extends StatefulWidget {
  const VoiceRecordTimer({super.key, required this.duration});

  final Duration duration;

  @override
  State<VoiceRecordTimer> createState() => _VoiceRecordTimerState();
}

class _VoiceRecordTimerState extends State<VoiceRecordTimer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    final minutes = d.inMinutes.toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: Tween<double>(begin: 0.35, end: 1.0).animate(_pulse),
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          _format(widget.duration),
          style: AppTextStyles.inputText.copyWith(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
