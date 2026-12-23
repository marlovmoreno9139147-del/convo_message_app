import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class ChatComposerBar extends StatelessWidget {
  const ChatComposerBar({
    super.key,
    required this.controller,
    required this.canSend,
    required this.onSend,
    this.isEnabled = true,
    this.accentColor,
  });

  final TextEditingController controller;
  final bool canSend;
  final VoidCallback onSend;
  final bool isEnabled;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final active = isEnabled && canSend;
    final accent = accentColor ?? palette.primary;

    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(top: BorderSide(color: palette.cardDivider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.md,
                AppSpacing.s12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.inputFill,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: palette.cardBorder, width: 1),
                      ),
                      child: TextField(
                        controller: controller,
                        enabled: isEnabled,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) {
                          if (active) onSend();
                        },
                        cursorColor: accent,
                        style: AppTextStyles.inputText.copyWith(
                          color: palette.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Message...',
                          hintStyle: AppTextStyles.inputHint.copyWith(
                            color: palette.textMuted,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        color: active ? accent : palette.searchFill,
                        shape: BoxShape.circle,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: active ? onSend : null,
                          customBorder: const CircleBorder(),
                          child: Center(
                            child: Icon(
                              Icons.send_rounded,
                              size: 20,
                              color: active ? Colors.white : palette.textMuted,
                            ),
                          ),
                        ),
                      ),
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
