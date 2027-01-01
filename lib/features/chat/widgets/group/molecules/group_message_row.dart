import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../shared/widgets/atoms/app_avatar.dart';
import '../../../models/chat_message.dart';
import '../../../models/chat_theme_option.dart';
import '../../../models/message_attachment.dart';
import '../../../services/voice_playback_controller.dart';
import '../../chat_message_bubble.dart';

/// Displays a message bubble inside a group chat. For incoming messages, shows
/// the sender's name above the first bubble in a group and a compact avatar
/// aligned with the last bubble in that sender's group.
class GroupMessageRow extends StatelessWidget {
  const GroupMessageRow({
    super.key,
    required this.message,
    required this.isMine,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.senderName,
    this.senderPhotoUrl,
    this.currentUid,
    this.isPinned = false,
    this.onReact,
    this.onPinToggle,
    this.onDeleteForMe,
    this.onDeleteForEveryone,
    this.accentColor,
    this.bubbleGradient,
    this.bubbleEffect = ChatBubbleEffect.none,
    this.bubbleGradientColors,
    this.playbackController,
    this.isDownloadingFile = false,
    this.onImageTap,
    this.onFileTap,
    this.onLinkTap,
    this.onRetryUpload,
    this.onAudioError,
  });

  final ChatMessage message;
  final bool isMine;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final String senderName;
  final String? senderPhotoUrl;
  final String? currentUid;
  final bool isPinned;
  final ValueChanged<String>? onReact;
  final VoidCallback? onPinToggle;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onDeleteForEveryone;
  final Color? accentColor;
  final Gradient? bubbleGradient;
  final ChatBubbleEffect bubbleEffect;
  final List<Color>? bubbleGradientColors;
  final VoicePlaybackController? playbackController;
  final bool isDownloadingFile;
  final VoidCallback? onImageTap;
  final ValueChanged<MessageAttachment>? onFileTap;
  final ValueChanged<String>? onLinkTap;
  final VoidCallback? onRetryUpload;
  final ValueChanged<Object>? onAudioError;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final bubble = ChatMessageBubble(
      message: message,
      isMine: isMine,
      isFirstInGroup: isFirstInGroup,
      isLastInGroup: isLastInGroup,
      currentUid: currentUid,
      isPinned: isPinned,
      onReact: onReact,
      onPinToggle: onPinToggle,
      onDeleteForMe: onDeleteForMe,
      onDeleteForEveryone: onDeleteForEveryone,
      accentColor: accentColor,
      bubbleGradient: bubbleGradient,
      bubbleEffect: bubbleEffect,
      bubbleGradientColors: bubbleGradientColors,
      playbackController: playbackController,
      isDownloadingFile: isDownloadingFile,
      onImageTap: onImageTap,
      onFileTap: onFileTap,
      onLinkTap: onLinkTap,
      onRetryUpload: onRetryUpload,
      onAudioError: onAudioError,
    );

    if (isMine) return bubble;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 28,
          child: isLastInGroup
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: AppAvatar(size: 28, imageUrl: senderPhotoUrl),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isFirstInGroup)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    0,
                  ),
                  child: Text(
                    senderName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: palette.sectionLabel,
                    ),
                  ),
                ),
              Transform.translate(offset: const Offset(-8, 0), child: bubble),
            ],
          ),
        ),
      ],
    );
  }
}
