import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../models/chat_message.dart';
import 'chat_date_separator.dart';

class ChatMessageBubble extends StatefulWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    this.accentColor,
    this.bubbleGradient,
  });

  final Color? accentColor;
  final Gradient? bubbleGradient;
  final ChatMessage message;
  final bool isMine;
  final bool isFirstInGroup;
  final bool isLastInGroup;

  @override
  State<ChatMessageBubble> createState() => _ChatMessageBubbleState();
}

class _ChatMessageBubbleState extends State<ChatMessageBubble> {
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxWidth = (MediaQuery.sizeOf(context).width * 0.74).clamp(
      180.0,
      320.0,
    );
    final showMeta = _showTimestamp || widget.message.isPending;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: widget.isFirstInGroup ? AppSpacing.sm : 3,
        bottom: widget.isLastInGroup ? AppSpacing.xs : 0,
      ),
      child: Column(
        crossAxisAlignment: widget.isMine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() => _showTimestamp = !_showTimestamp),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.isMine
                      ? (widget.bubbleGradient == null
                            ? (widget.accentColor ?? palette.primary)
                            : null)
                      : palette.cardBg,
                  gradient: widget.isMine ? widget.bubbleGradient : null,
                  borderRadius: _bubbleRadius(),
                  border: widget.isMine
                      ? null
                      : Border.all(color: palette.cardBorder, width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text(
                    widget.message.text,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: widget.isMine ? Colors.white : palette.textPrimary,
                      height: 1.38,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (showMeta) ...[
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                formatMessageTime(widget.message.createdAt),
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
