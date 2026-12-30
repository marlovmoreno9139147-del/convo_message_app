import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';

class AiComposerBar extends StatelessWidget {
  const AiComposerBar({
    super.key,
    required this.controller,
    required this.canSend,
    required this.isThinking,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool canSend;
  final bool isThinking;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeSend = canSend && !isThinking;

    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(
          top: BorderSide(color: palette.cardDivider, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          enabled: !isThinking,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) {
                            if (activeSend) onSend();
                          },
                          style: AppTextStyles.inputText.copyWith(
                            color: palette.textPrimary,
                            fontSize: 14.5,
                          ),
                          decoration: InputDecoration(
                            hintText: isThinking
                                ? 'Convo AI is thinking…'
                                : 'Ask Convo AI anything…',
                            hintStyle: AppTextStyles.inputHint.copyWith(
                              color: palette.textMuted,
                            ),
                            filled: true,
                            fillColor: palette.inputFill,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: palette.inputBorder,
                              ),
                            ),
                            disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: palette.cardDivider,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide(
                                color: palette.primary,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: Material(
                          color: activeSend
                              ? palette.primary
                              : palette.searchFill,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: activeSend ? onSend : null,
                            customBorder: const CircleBorder(),
                            child: Center(
                              child: isThinking
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: palette.textSecondary,
                                      ),
                                    )
                                  : Icon(
                                      Icons.arrow_upward_rounded,
                                      size: 21,
                                      color: activeSend
                                          ? Colors.white
                                          : palette.textMuted,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'AI responses may be inaccurate. Ready for Firebase AI Logic.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.captionMuted.copyWith(
                      fontSize: 10.5,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
