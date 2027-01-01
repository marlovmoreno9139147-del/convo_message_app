import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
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

  final Color? accentColor;
  final Gradient? bubbleGradient;
  final ChatBubbleEffect bubbleEffect;
  final List<Color>? bubbleGradientColors;
  final ChatMessage message;
  final bool isMine;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final String? currentUid;
  final bool isPinned;
  final ValueChanged<String>? onReact;
  final VoidCallback? onPinToggle;
  final VoidCallback? onDeleteForMe;
  final VoidCallback? onDeleteForEveryone;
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

  List<ChatMessagePopupMenuItem> _buildPopupActions() {
    final msg = widget.message;
    final actions = <ChatMessagePopupMenuItem>[];

    if (msg.isDeleted) {
      if (widget.isMine && widget.onDeleteForMe != null) {
        actions.add(
          const ChatMessagePopupMenuItem(
            action: ChatMessagePopupAction.deleteMessage,
            label: 'Remove for me',
            icon: Icons.delete_outline_rounded,
            isDestructive: true,
          ),
        );
      }
      return actions;
    }

    if (msg.text.trim().isNotEmpty) {
      actions.add(
        const ChatMessagePopupMenuItem(
          action: ChatMessagePopupAction.copyText,
          label: 'Copy text',
          icon: Icons.copy_rounded,
        ),
      );
    }

    final linkUrl = _extractCopyableUrl(msg);
    if (linkUrl != null) {
      actions.add(
        const ChatMessagePopupMenuItem(
          action: ChatMessagePopupAction.copyLink,
          label: 'Copy link',
          icon: Icons.link_rounded,
        ),
      );
    }

    if (msg.messageType == ChatMessageType.image && widget.onImageTap != null) {
      actions.add(
        const ChatMessagePopupMenuItem(
          action: ChatMessagePopupAction.viewImage,
          label: 'View image',
          icon: Icons.open_in_full_rounded,
        ),
      );
    }

    if (msg.messageType == ChatMessageType.file &&
        msg.attachment != null &&
        widget.onFileTap != null) {
      actions.add(
        const ChatMessagePopupMenuItem(
          action: ChatMessagePopupAction.openFile,
          label: 'Open file',
          icon: Icons.file_download_outlined,
        ),
      );
    }

    if (widget.isMine && widget.onPinToggle != null) {
      actions.add(
        ChatMessagePopupMenuItem(
          action: widget.isPinned
              ? ChatMessagePopupAction.unpinMessage
              : ChatMessagePopupAction.pinMessage,
          label: widget.isPinned ? 'Unpin message' : 'Pin message',
          icon: widget.isPinned
              ? Icons.push_pin_outlined
              : Icons.push_pin_rounded,
        ),
      );
    }

    if (widget.isMine &&
        (widget.onDeleteForMe != null || widget.onDeleteForEveryone != null)) {
      actions.add(
        const ChatMessagePopupMenuItem(
          action: ChatMessagePopupAction.deleteMessage,
          label: 'Delete message',
          icon: Icons.delete_outline_rounded,
          isDestructive: true,
        ),
      );
    }

    return actions;
  }

  String? _extractCopyableUrl(ChatMessage msg) {
    final linkUrl = msg.linkPreview?.url.trim() ?? '';
    if (linkUrl.isNotEmpty) return linkUrl;
    final attUrl = msg.attachment?.url.trim() ?? '';
    if (attUrl.isNotEmpty) return attUrl;
    final text = msg.text.trim();
    if (msg.messageType == ChatMessageType.link && text.startsWith('http')) {
      return text;
    }
    return null;
  }

  Future<void> _openMessageOptionsPopup() async {
    if (widget.message.isPending || widget.message.isUploadFailed) return;

    final box = _bubbleKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;

    final myEmoji = widget.currentUid != null
        ? widget.message.reactionFor(widget.currentUid!)
        : null;
    final actions = _buildPopupActions();
    final canReact = widget.onReact != null && !widget.message.isDeleted;

    if (!canReact && actions.isEmpty) return;

    final result = await showChatMessageOptionsPopup(
      context: context,
      anchorRect: rect,
      alignRight: widget.isMine,
      selectedEmoji: myEmoji,
      showReactions: canReact,
      actions: actions,
      timestampLabel: widget.message.createdAt != null
          ? formatMessageTime(widget.message.createdAt)
          : null,
    );

    if (result == null || !mounted) return;

    if (result.emoji != null && widget.onReact != null) {
      widget.onReact!(result.emoji!);
      return;
    }

    switch (result.action) {
      case ChatMessagePopupAction.copyText:
        await Clipboard.setData(ClipboardData(text: widget.message.text));
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Message copied to clipboard.');
      case ChatMessagePopupAction.copyLink:
        final url = _extractCopyableUrl(widget.message);
        if (url != null) {
          await Clipboard.setData(ClipboardData(text: url));
          if (!mounted) return;
          AppSnackBar.showSuccess(context, 'Link copied to clipboard.');
        }
      case ChatMessagePopupAction.viewImage:
        widget.onImageTap?.call();
      case ChatMessagePopupAction.openFile:
        final att = widget.message.attachment;
        if (att != null) widget.onFileTap?.call(att);
      case ChatMessagePopupAction.pinMessage:
      case ChatMessagePopupAction.unpinMessage:
        widget.onPinToggle?.call();
      case ChatMessagePopupAction.deleteMessage:
        if (widget.message.isDeleted) {
          widget.onDeleteForMe?.call();
        } else {
          await _showDeleteOptionsDialog();
        }
      case null:
        break;
    }
  }

  Future<void> _showDeleteOptionsDialog() async {
    final palette = context.palette;
    final canDeleteEveryone =
        widget.isMine && widget.onDeleteForEveryone != null;
    final canDeleteMe = widget.onDeleteForMe != null;
    if (!canDeleteEveryone && !canDeleteMe) return;

    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.cardBorder),
        ),
        title: Text(
          'Delete message?',
          style: AppTextStyles.settingsTitle.copyWith(
            color: palette.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Choose whether to remove this message only for yourself or delete it for everyone in the chat.',
          style: AppTextStyles.settingsSubtitle.copyWith(
            color: palette.sectionLabel,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canDeleteEveryone)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.dangerText,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop('everyone'),
                  child: const Text('Delete for everyone'),
                ),
              if (canDeleteEveryone && canDeleteMe) const SizedBox(height: 8),
              if (canDeleteMe)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.textPrimary,
                    side: BorderSide(color: palette.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop('me'),
                  child: const Text('Delete for me'),
                ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: palette.sectionLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == 'everyone') {
      widget.onDeleteForEveryone?.call();
    } else if (choice == 'me') {
      widget.onDeleteForMe?.call();
    }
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
                onLongPress: _openMessageOptionsPopup,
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
                      child: widget.message.isDeleted
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.block_rounded,
                                    size: 14,
                                    color: widget.isMine
                                        ? Colors.white70
                                        : palette.textMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    widget.isMine
                                        ? 'You deleted this message'
                                        : 'This message was deleted',
                                    style: AppTextStyles.chatSubtitle.copyWith(
                                      fontStyle: FontStyle.italic,
                                      color: widget.isMine
                                          ? Colors.white70
                                          : palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : MessageAttachmentRenderer(
                              message: widget.message,
                              isMine: widget.isMine,
                              playbackController: widget.playbackController,
                              isDownloadingFile: widget.isDownloadingFile,
                              timestampOverlay:
                                  _showTimestamp && isCaptionlessImage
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
