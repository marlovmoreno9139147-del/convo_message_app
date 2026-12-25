import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../shared/widgets/atoms/app_avatar.dart';
import '../../../models/chat_message.dart';
import '../../../models/chat_theme_option.dart';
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
    this.onReact,
    this.accentColor,
    this.bubbleGradient,
    this.bubbleEffect = ChatBubbleEffect.none,
    this.bubbleGradientColors,
  });

  final ChatMessage message;
  final bool isMine;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final String senderName;
  final String? senderPhotoUrl;
  final String? currentUid;
  final ValueChanged<String>? onReact;
  final Color? accentColor;
  final Gradient? bubbleGradient;
  final ChatBubbleEffect bubbleEffect;
  final List<Color>? bubbleGradientColors;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final bubble = ChatMessageBubble(
      message: message,
      isMine: isMine,
      isFirstInGroup: isFirstInGroup,
      isLastInGroup: isLastInGroup,
      currentUid: currentUid,
      onReact: onReact,
      accentColor: accentColor,
      bubbleGradient: bubbleGradient,
      bubbleEffect: bubbleEffect,
      bubbleGradientColors: bubbleGradientColors,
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
              Transform.translate(
                offset: const Offset(-8, 0),
                child: bubble,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
