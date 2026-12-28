import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../core/utils/url_utils.dart';
import '../../../models/chat_message.dart';
import '../../../models/message_attachment.dart';
import '../../../services/voice_playback_controller.dart';
import '../molecules/file_message_tile.dart';
import '../molecules/image_message_tile.dart';
import '../molecules/link_preview_card.dart';
import '../molecules/voice_message_player.dart';

class MessageAttachmentRenderer extends StatelessWidget {
  const MessageAttachmentRenderer({
    super.key,
    required this.message,
    required this.isMine,
    this.playbackController,
    this.isDownloadingFile = false,
    this.timestampOverlay,
    this.onImageTap,
    this.onFileTap,
    this.onLinkTap,
    this.onRetryUpload,
    this.onAudioError,
  });

  final ChatMessage message;
  final bool isMine;
  final VoicePlaybackController? playbackController;
  final bool isDownloadingFile;
  final String? timestampOverlay;
  final VoidCallback? onImageTap;
  final ValueChanged<MessageAttachment>? onFileTap;
  final ValueChanged<String>? onLinkTap;
  final VoidCallback? onRetryUpload;
  final ValueChanged<Object>? onAudioError;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textColor = isMine ? Colors.white : palette.textPrimary;
    final linkColor = isMine ? Colors.white : palette.link;
    final isUploading = message.uploadStatus == MessageUploadStatus.sending;
    final isFailed = message.uploadStatus == MessageUploadStatus.failed;
    final trimmedText = message.text.trim();

    return switch (message.messageType) {
      ChatMessageType.image => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ImageMessageTile(
            attachment: message.attachment,
            localBytes: message.localBytes,
            heroTag: message.isPending ? null : 'chat_img_${message.id}',
            isUploading: isUploading,
            isFailed: isFailed,
            timestampLabel: trimmedText.isEmpty ? timestampOverlay : null,
            onTap: isFailed ? onRetryUpload : onImageTap,
          ),
          if (trimmedText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: _LinkifiedMessageText(
                text: message.text,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: textColor,
                  height: 1.38,
                ),
                linkColor: linkColor,
                onLinkTap: onLinkTap,
              ),
            ),
        ],
      ),
      ChatMessageType.voice => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: message.attachment != null && playbackController != null
            ? VoiceMessagePlayer(
                messageId: message.id,
                attachment: message.attachment!,
                playbackController: playbackController!,
                onDarkSurface: isMine,
                isUploading: isUploading,
                isFailed: isFailed,
                onRetry: onRetryUpload,
                onError: onAudioError,
              )
            : Text(
                message.previewLabel,
                style: AppTextStyles.bodyMedium.copyWith(color: textColor),
              ),
      ),
      ChatMessageType.file => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.attachment != null)
              FileMessageTile(
                attachment: message.attachment!,
                onDarkSurface: isMine,
                isUploading: isUploading,
                isDownloading: isDownloadingFile,
                isFailed: isFailed,
                onTap: isFailed
                    ? onRetryUpload
                    : () => onFileTap?.call(message.attachment!),
              ),
            if (trimmedText.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              _LinkifiedMessageText(
                text: message.text,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: textColor,
                  height: 1.38,
                ),
                linkColor: linkColor,
                onLinkTap: onLinkTap,
              ),
            ],
          ],
        ),
      ),
      ChatMessageType.link => Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (trimmedText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _LinkifiedMessageText(
                  text: message.text,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: textColor,
                    height: 1.38,
                  ),
                  linkColor: linkColor,
                  onLinkTap: onLinkTap,
                ),
              ),
            if (message.linkPreview != null &&
                message.linkPreview!.hasMetadata) ...[
              if (trimmedText.isNotEmpty) const SizedBox(height: AppSpacing.sm),
              LinkPreviewCard(
                preview: message.linkPreview!,
                onDarkSurface: isMine,
                onTap: () => onLinkTap?.call(message.linkPreview!.url),
              ),
            ],
          ],
        ),
      ),
      ChatMessageType.text => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(
          message.text,
          style: AppTextStyles.bodyMedium.copyWith(
            color: textColor,
            height: 1.38,
          ),
        ),
      ),
    };
  }
}

class _LinkifiedMessageText extends StatefulWidget {
  const _LinkifiedMessageText({
    required this.text,
    required this.style,
    required this.linkColor,
    this.onLinkTap,
  });

  final String text;
  final TextStyle style;
  final Color linkColor;
  final ValueChanged<String>? onLinkTap;

  @override
  State<_LinkifiedMessageText> createState() => _LinkifiedMessageTextState();
}

class _LinkifiedMessageTextState extends State<_LinkifiedMessageText> {
  static final RegExp _urlPattern = RegExp(
    r'''(?<![@\w])((?:https?:\/\/|www\.)[^\s<>"{}|\\^`\[\]]+)''',
    caseSensitive: false,
  );

  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();

    final text = widget.text;
    final matches = _urlPattern.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text, style: widget.style);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final raw = match.group(1) ?? '';
      final normalized = UrlUtils.normalizeHttpUri(raw)?.toString();
      if (normalized != null && widget.onLinkTap != null) {
        final recognizer = TapGestureRecognizer()
          ..onTap = () => widget.onLinkTap!(normalized);
        _recognizers.add(recognizer);
        spans.add(
          TextSpan(
            text: raw,
            recognizer: recognizer,
            style: widget.style.copyWith(
              color: widget.linkColor,
              decoration: TextDecoration.underline,
              decorationColor: widget.linkColor,
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: raw));
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(TextSpan(style: widget.style, children: spans));
  }
}
