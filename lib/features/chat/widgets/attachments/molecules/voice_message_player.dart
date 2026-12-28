import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../models/message_attachment.dart';
import '../../../services/voice_playback_controller.dart';
import '../atoms/attachment_progress_ring.dart';
import '../atoms/voice_play_button.dart';
import '../atoms/voice_waveform_bar.dart';

class VoiceMessagePlayer extends StatelessWidget {
  const VoiceMessagePlayer({
    super.key,
    required this.messageId,
    required this.attachment,
    required this.playbackController,
    this.onDarkSurface = false,
    this.isUploading = false,
    this.isFailed = false,
    this.onRetry,
    this.onError,
  });

  final String messageId;
  final MessageAttachment attachment;
  final VoicePlaybackController playbackController;
  final bool onDarkSurface;
  final bool isUploading;
  final bool isFailed;
  final VoidCallback? onRetry;
  final ValueChanged<Object>? onError;

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final buttonBg = onDarkSurface
        ? Colors.white.withValues(alpha: 0.22)
        : palette.primary;
    const buttonIcon = Colors.white;
    final activeBar = onDarkSurface ? Colors.white : palette.primary;
    final inactiveBar = onDarkSurface
        ? Colors.white.withValues(alpha: 0.35)
        : palette.cardBorder;
    final metaColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.85)
        : palette.textSecondary;

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 210, maxWidth: 260),
      child: ListenableBuilder(
        listenable: playbackController,
        builder: (context, _) {
          final isActive = playbackController.isActive(messageId);
          final isPlaying = playbackController.isPlayingMessage(messageId);
          final isBuffering = playbackController.isBufferingMessage(messageId);
          final progress = playbackController.progressFor(
            messageId,
            fallbackDurationMs: attachment.durationMs,
          );
          final displayLabel = isActive
              ? _formatDuration(playbackController.positionFor(messageId))
              : attachment.formattedDuration;

          return Row(
            children: [
              if (isUploading || isFailed)
                GestureDetector(
                  onTap: isFailed ? onRetry : null,
                  child: AttachmentProgressRing(
                    isFailed: isFailed,
                    size: 38,
                    backgroundColor: buttonBg,
                  ),
                )
              else
                VoicePlayButton(
                  isPlaying: isPlaying,
                  isBuffering: isBuffering,
                  backgroundColor: buttonBg,
                  iconColor: buttonIcon,
                  onTap: () async {
                    try {
                      await playbackController.togglePlay(
                        messageId: messageId,
                        url: attachment.url,
                        fallbackDurationMs: attachment.durationMs,
                      );
                    } catch (e) {
                      onError?.call(e);
                    }
                  },
                ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VoiceWaveformBar(
                      samples: attachment.waveform,
                      progress: progress,
                      activeColor: activeBar,
                      inactiveColor: inactiveBar,
                      height: 24,
                      onSeek: isActive && !isUploading && !isFailed
                          ? (fraction) => playbackController.seek(
                              messageId: messageId,
                              fraction: fraction,
                              fallbackDurationMs: attachment.durationMs,
                            )
                          : null,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          displayLabel,
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 11,
                            color: metaColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (isActive && attachment.formattedDuration != '0:00')
                          Text(
                            attachment.formattedDuration,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 11,
                              color: metaColor.withValues(alpha: 0.72),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
