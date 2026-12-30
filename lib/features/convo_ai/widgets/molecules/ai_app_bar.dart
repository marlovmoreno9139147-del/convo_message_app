import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../atoms/ai_avatar.dart';

class AiAppBar extends StatelessWidget {
  const AiAppBar({
    super.key,
    required this.isThinking,
    required this.canReset,
    required this.onNewChat,
    this.onBack,
  });

  final bool isThinking;
  final bool canReset;
  final VoidCallback onNewChat;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.topBarBg,
        border: Border(
          bottom: BorderSide(
            color: context.isDarkMode
                ? Colors.transparent
                : palette.cardDivider,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SizedBox(
              height: AppSpacing.topBarHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    IconButton(
                      onPressed:
                          onBack ?? () => Navigator.of(context).maybePop(),
                      tooltip: 'Back',
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        size: 32,
                        color: palette.chevron,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const AiAvatar(size: 38),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Convo AI',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.settingsTitle.copyWith(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            isThinking ? 'Thinking…' : 'AI assistant · Ready',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.settingsSubtitle.copyWith(
                              color: isThinking
                                  ? palette.primary
                                  : palette.sectionLabel,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: canReset ? onNewChat : null,
                      tooltip: 'Delete chat',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 22,
                        color: canReset
                            ? palette.dangerText
                            : palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
