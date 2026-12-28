import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../atoms/voice_record_timer.dart';
import '../atoms/voice_waveform_bar.dart';

class VoiceRecorderBar extends StatelessWidget {
  const VoiceRecorderBar({
    super.key,
    required this.duration,
    required this.amplitudes,
    required this.onCancel,
    required this.onStopAndSend,
    this.accentColor,
  });

  final Duration duration;
  final List<double> amplitudes;
  final VoidCallback onCancel;
  final VoidCallback onStopAndSend;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = accentColor ?? palette.primary;

    return Row(
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: Material(
            color: palette.dangerPressedBg,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onCancel,
              customBorder: const CircleBorder(),
              child: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: palette.dangerText,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            decoration: BoxDecoration(
              color: palette.inputFill,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.cardBorder, width: 1),
            ),
            child: Row(
              children: [
                VoiceRecordTimer(duration: duration),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: VoiceWaveformBar(
                    samples: amplitudes,
                    progress: 1.0,
                    activeColor: accent,
                    inactiveColor: palette.cardBorder,
                    height: 24,
                    barWidth: 2.5,
                    spacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 46,
          height: 46,
          child: Material(
            color: accent,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onStopAndSend,
              customBorder: const CircleBorder(),
              child: const Center(
                child: Icon(Icons.send_rounded, size: 20, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
