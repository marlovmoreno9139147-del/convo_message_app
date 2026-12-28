import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../models/chat_message.dart';
import '../models/chat_theme_option.dart';
import '../models/message_attachment.dart';
import '../services/voice_playback_controller.dart';
import 'animated_chat_bubble_surface.dart';
import 'attachments/organisms/message_attachment_renderer.dart';
import 'chat_date_separator.dart';
import 'chat_reaction_picker.dart';

class ChatMessageBubble extends StatefulWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.currentUid,
    this.onReact,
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

  final Color? accentColor;
  final Gradient? bubbleGradient;
  final ChatBubbleEffect bubbleEffect;
  final List<Color>? bubbleGradientColors;
  final ChatMessage message;
  final bool isMine;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final String? currentUid;
  final ValueChanged<String>? onReact;
  final VoicePlaybackController? playbackController;
  final bool isDownloadingFile;
  final VoidCallback? onImageTap;
  final ValueChanged<MessageAttachment>? onFileTap;
  final ValueChanged<String>? onLinkTap;
  final VoidCallback? onRetryUpload;
  final ValueChanged<Object>? onAudioError;

  @override
  State<ChatMessageBubble> createState() => _ChatMessageBubbleState();
}

class _ChatMessageBubbleState extends State<ChatMessageBubble> {
  final GlobalKey _bubbleKey = GlobalKey();
  bool _showTimestamp = false;

  BorderRadius _bubbleRadius() {
    const double large = 18;
    const double small = 6;

    if (widget.isMine) {
      return BorderRadius.only(
        topLeft: const Radius.circular(large),
        bottomLeft: const Radius.circular(large),
        topRight: Radius.circular(widget.isFirstInGroup ? large : small),
        bottomRight: Radius.circular(widget.isLastInGroup ? large : small),
      );
    }

    return BorderRadius.only(
      topRight: const Radius.circular(large),
      bottomRight: const Radius.circular(large),
      topLeft: Radius.circular(widget.isFirstInGroup ? large : small),
      bottomLeft: Radius.circular(widget.isLastInGroup ? large : small),
    );
  }

  Future<void> _openReactionPicker() async {
    final onReact = widget.onReact;
    if (onReact == null ||
        widget.message.isPending ||
        widget.message.isUploadFailed) {
      return;
    }

    final box = _bubbleKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;

    final myEmoji = widget.currentUid != null
        ? widget.message.reactionFor(widget.currentUid!)
        : null;

    final picked = await showChatReactionPicker(
      context: context,
      anchorRect: rect,
      alignRight: widget.isMine,
      selectedEmoji: myEmoji,
    );

    if (picked != null && mounted) {
      onReact(picked);
    }
  }

  Widget _buildReactionBadge(ConvoPalette palette) {
    final entries = widget.message.reactionCounts;
    final visibleEmojis = entries.take(3).map((e) => e.key).toList();
    final total = widget.message.totalReactions;
    final hasMyReaction =
        widget.currentUid != null &&
        widget.message.reactionFor(widget.currentUid!) != null;

    return GestureDetector(
      onTap: _openReactionPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: hasMyReaction ? palette.primary : palette.cardBorder,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < visibleEmojis.length; i++) ...[
              if (i > 0) const SizedBox(width: 1),
              Text(
                visibleEmojis[i],
                style: const TextStyle(fontSize: 12, height: 1.15),
              ),
            ],
            if (total > 1) ...[
              const SizedBox(width: 3),
              Text(
                '$total',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxWidth = (MediaQuery.sizeOf(context).width * 0.74).clamp(
      180.0,
      320.0,
    );
    final isCaptionlessImage =
        widget.message.messageType == ChatMessageType.image &&
        widget.message.text.trim().isEmpty;
    final showMeta =
        (_showTimestamp && !isCaptionlessImage) ||
        widget.message.isPending ||
        widget.message.isUploadFailed;
    final hasReactions = widget.message.hasReactions;
    final radius = _bubbleRadius();

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: widget.isFirstInGroup ? AppSpacing.sm : 3,
        bottom:
            (widget.isLastInGroup ? AppSpacing.xs : 0) +
            (hasReactions ? 10 : 0),
      ),
      child: Column(
        crossAxisAlignment: widget.isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                key: _bubbleKey,
                onTap: () => setState(() => _showTimestamp = !_showTimestamp),
                onLongPress: _openReactionPicker,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: AnimatedChatBubbleSurface(
                    borderRadius: radius,
                    effect: widget.isMine
                        ? widget.bubbleEffect
                        : ChatBubbleEffect.none,
                    color: widget.isMine
                        ? (widget.bubbleGradient == null
                              ? (widget.accentColor ?? palette.primary)
                              : null)
                        : palette.cardBg,
                    gradient: widget.isMine ? widget.bubbleGradient : null,
                    gradientColors: widget.isMine
                        ? widget.bubbleGradientColors
                        : null,
                    border: widget.isMine
                        ? null
                        : Border.all(color: palette.cardBorder, width: 1),
                    child: ClipRRect(
                      borderRadius: radius,
                      child: MessageAttachmentRenderer(
                        message: widget.message,
                        isMine: widget.isMine,
                        playbackController: widget.playbackController,
                        isDownloadingFile: widget.isDownloadingFile,
                        timestampOverlay: _showTimestamp && isCaptionlessImage
                            ? formatMessageTime(widget.message.createdAt)
                            : null,
                        onImageTap: widget.onImageTap,
                        onFileTap: widget.onFileTap,
                        onLinkTap: widget.onLinkTap,
                        onRetryUpload: widget.onRetryUpload,
                        onAudioError: widget.onAudioError,
                      ),
                    ),
                  ),
                ),
              ),
              if (hasReactions)
                Positioned(
                  bottom: -12,
                  right: widget.isMine ? 8 : null,
                  left: widget.isMine ? null : 8,
                  child: _buildReactionBadge(palette),
                ),
            ],
          ),
          if (showMeta) ...[
            SizedBox(height: hasReactions ? 14 : 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: widget.message.isUploadFailed
                  ? GestureDetector(
                      onTap: widget.onRetryUpload,
                      child: Text(
                        'Failed to send • Tap to retry',
                        style: AppTextStyles.caption.copyWith(
                          color: palette.dangerText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : Text(
                      widget.message.isPending
                          ? 'Sending…'
                          : formatMessageTime(widget.message.createdAt),
                      style: AppTextStyles.captionMuted.copyWith(
                        color: palette.textMuted,
                        fontSize: 11,
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
