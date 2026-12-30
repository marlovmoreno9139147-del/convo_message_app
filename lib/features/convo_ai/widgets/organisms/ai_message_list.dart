import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../models/ai_message.dart';
import '../atoms/ai_avatar.dart';
import '../atoms/ai_typing_dots.dart';
import '../molecules/ai_message_bubble.dart';

class AiMessageList extends StatelessWidget {
  const AiMessageList({
    super.key,
    required this.messages,
    required this.isThinking,
    required this.scrollController,
  });

  final List<AiMessage> messages;
  final bool isThinking;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final itemCount = messages.length + (isThinking ? 1 : 0);

    return ListView.builder(
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const AiAvatar(size: 30),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                      bottomLeft: Radius.circular(18),
                    ),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: const AiTypingDots(),
                ),
              ],
            ),
          );
        }

        return AiMessageBubble(message: messages[index]);
      },
    );
  }
}
