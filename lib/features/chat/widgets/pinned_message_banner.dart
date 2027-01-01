import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

/// Compact banner shown beneath the chat room app bar when a message is pinned.
class PinnedMessageBanner extends StatelessWidget {
  const PinnedMessageBanner({
    super.key,
    required this.text,
    this.onUnpin,
    this.onTap,
  });

  final String text;
  final VoidCallback? onUnpin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: palette.cardBg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            8,
            AppSpacing.xs,
            8,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: palette.cardDivider, width: 1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 30,
                decoration: BoxDecoration(
                  color: palette.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.push_pin_rounded,
                size: 15,
                color: palette.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Pinned message',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.primary,
                      ),
                    ),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.chatSubtitle.copyWith(
                        fontSize: 12.5,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onUnpin != null)
                IconButton(
                  onPressed: onUnpin,
                  tooltip: 'Unpin message',
                  iconSize: 18,
                  color: palette.textMuted,
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
