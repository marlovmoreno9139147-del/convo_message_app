import 'package:flutter/material.dart';

import '../models/message_attachment.dart';
import '../services/attachment_picker_service.dart';
import 'attachments/organisms/chat_composer_container.dart';

class ChatComposerBar extends StatelessWidget {
  const ChatComposerBar({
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
    return ChatComposerContainer(
      controller: controller,
      canSend: canSend,
      onSend: onSend,
      isEnabled: isEnabled,
      accentColor: accentColor,
      onAttachPressed: onAttachPressed,
      onStartVoiceRecord: onStartVoiceRecord,
      onCancelVoiceRecord: onCancelVoiceRecord,
      onStopAndSendVoiceRecord: onStopAndSendVoiceRecord,
      isRecording: isRecording,
      recordingDuration: recordingDuration,
      recordingAmplitudes: recordingAmplitudes,
      stagedAttachment: stagedAttachment,
      linkPreview: linkPreview,
      isLoadingLinkPreview: isLoadingLinkPreview,
      onDismissPreview: onDismissPreview,
      isSendingAttachment: isSendingAttachment,
    );
  }
}
