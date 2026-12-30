import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../models/ai_message.dart';
import '../../services/convo_ai_history_store.dart';
import '../atoms/ai_avatar.dart';

/// Pinned Convo AI row rendered at the top of the Home chat list.
class ConvoAiHomeTile extends StatelessWidget {
  const ConvoAiHomeTile({
    super.key,
    required this.currentUid,
    required this.timeFormatter,
    required this.onTap,
  });

  static const double avatarSize = 48;

  final String currentUid;
  final String Function(DateTime? dateTime) timeFormatter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ValueListenableBuilder<List<AiMessage>>(
      valueListenable: ConvoAiHistoryStore.instance.listenableFor(currentUid),
      builder: (context, messages, _) {
        final last = messages.isNotEmpty ? messages.last : null;
        final preview = last == null
            ? 'Ask me anything'
            : (last.isUser ? 'You: ${last.text}' : last.text);
        final timeLabel = last != null ? timeFormatter(last.createdAt) : '';

        return InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 10,
            ),
            child: Row(
              children: [
                const AiAvatar(size: avatarSize),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Convo AI',
                            style: AppTextStyles.chatTitle.copyWith(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: palette.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              'AI',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                                height: 1.1,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (timeLabel.isNotEmpty)
                            Text(
                              timeLabel,
                              style: AppTextStyles.chatSubtitle.copyWith(
                                fontSize: 11.5,
                                color: palette.textMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        preview.replaceAll('\n', ' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.chatSubtitle.copyWith(
                          color: palette.sectionLabel,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
