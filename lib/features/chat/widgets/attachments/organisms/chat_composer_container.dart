import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../models/message_attachment.dart';
import '../../../services/attachment_picker_service.dart';
import '../molecules/composer_attachment_preview.dart';
import '../molecules/voice_recorder_bar.dart';

class ChatComposerContainer extends StatelessWidget {
  const ChatComposerContainer({
    super.key,
    required this.controller,
    required this.canSend,
    required this.onSend,
    this.isEnabled = true,
    this.accentColor,
    this.onAttachPressed,
    this.onStartVoiceRecord,
    this.onCancelVoiceRecord,
    this.onStopAndSendVoiceRecord,
    this.isRecording = false,
    this.recordingDuration = Duration.zero,
    this.recordingAmplitudes = const <double>[],
    this.stagedAttachment,
    this.linkPreview,
    this.isLoadingLinkPreview = false,
    this.onDismissPreview,
    this.isSendingAttachment = false,
  });

  final TextEditingController controller;
  final bool canSend;
  final VoidCallback onSend;
  final bool isEnabled;
  final Color? accentColor;
  final VoidCallback? onAttachPressed;
  final VoidCallback? onStartVoiceRecord;
  final VoidCallback? onCancelVoiceRecord;
  final VoidCallback? onStopAndSendVoiceRecord;
  final bool isRecording;
  final Duration recordingDuration;
  final List<double> recordingAmplitudes;
  final PickedAttachment? stagedAttachment;
  final MessageLinkPreview? linkPreview;
  final bool isLoadingLinkPreview;
  final VoidCallback? onDismissPreview;
  final bool isSendingAttachment;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = accentColor ?? palette.primary;
    final hasDraftMedia = stagedAttachment != null;
    final hasPreview =
        hasDraftMedia || linkPreview != null || isLoadingLinkPreview;
    final activeSend =
        isEnabled && (canSend || hasDraftMedia) && !isSendingAttachment;
    final showMic =
        !activeSend &&
        !isSendingAttachment &&
        isEnabled &&
        onStartVoiceRecord != null;

    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(top: BorderSide(color: palette.cardDivider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.md,
                AppSpacing.s12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasPreview && !isRecording)
                    ComposerAttachmentPreview(
                      stagedAttachment: stagedAttachment,
                      linkPreview: linkPreview,
                      isLoadingLink: isLoadingLinkPreview,
                      onDismiss: onDismissPreview ?? () {},
                    ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: isRecording
                        ? VoiceRecorderBar(
                            key: const ValueKey('voice_bar'),
                            duration: recordingDuration,
                            amplitudes: recordingAmplitudes,
                            accentColor: accent,
                            onCancel: onCancelVoiceRecord ?? () {},
                            onStopAndSend: onStopAndSendVoiceRecord ?? () {},
                          )
                        : Row(
                            key: const ValueKey('text_bar'),
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (onAttachPressed != null) ...[
                                SizedBox(
                                  width: 44,
                                  height: 46,
                                  child: Material(
                                    color: palette.searchFill,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: isEnabled && !isSendingAttachment
                                          ? onAttachPressed
                                          : null,
                                      customBorder: const CircleBorder(),
                                      child: Icon(
                                        Icons.add_rounded,
                                        size: 22,
                                        color: isEnabled
                                            ? palette.textPrimary
                                            : palette.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                              ],
                              Expanded(
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 46,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.inputFill,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: palette.cardBorder,
                                      width: 1,
                                    ),
                                  ),
                                  child: TextField(
                                    controller: controller,
                                    enabled: isEnabled,
                                    minLines: 1,
                                    maxLines: 5,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    textInputAction: TextInputAction.send,
                                    onSubmitted: (_) {
                                      if (activeSend) onSend();
                                    },
                                    cursorColor: accent,
                                    style: AppTextStyles.inputText.copyWith(
                                      color: palette.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: hasDraftMedia
                                          ? 'Add a caption...'
                                          : 'Message...',
                                      hintStyle: AppTextStyles.inputHint
                                          .copyWith(color: palette.textMuted),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              SizedBox(
                                width: 46,
                                height: 46,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  curve: Curves.easeOut,
                                  decoration: BoxDecoration(
                                    color: (activeSend || showMic)
                                        ? accent
                                        : palette.searchFill,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: isSendingAttachment
                                          ? null
                                          : (activeSend
                                                ? onSend
                                                : (showMic
                                                      ? onStartVoiceRecord
                                                      : null)),
                                      customBorder: const CircleBorder(),
                                      child: Center(
                                        child: isSendingAttachment
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              )
                                            : Icon(
                                                showMic
                                                    ? Icons.mic_rounded
                                                    : Icons.send_rounded,
                                                size: 20,
                                                color: (activeSend || showMic)
                                                    ? Colors.white
                                                    : palette.textMuted,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
