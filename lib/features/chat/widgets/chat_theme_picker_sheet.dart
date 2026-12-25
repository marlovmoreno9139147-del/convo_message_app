import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../models/chat_theme_option.dart';
import 'animated_chat_bubble_surface.dart';

class ChatThemePickerSheet extends StatefulWidget {
  const ChatThemePickerSheet({
    super.key,
    required this.initialThemeId,
    required this.peerName,
  });

  final String initialThemeId;
  final String peerName;

  /// Returns the newly selected `themeId`, or `null` if dismissed/unchanged.
  static Future<String?> show(
    BuildContext context, {
    required String initialThemeId,
    required String peerName,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.cardBg,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (_) => ChatThemePickerSheet(
        initialThemeId: initialThemeId,
        peerName: peerName,
      ),
    );
  }

  @override
  State<ChatThemePickerSheet> createState() => _ChatThemePickerSheetState();
}

class _ChatThemePickerSheetState extends State<ChatThemePickerSheet> {
  late String _selectedId = ChatThemeOption.fromId(widget.initialThemeId).id;

  ChatThemeOption get _selectedTheme => ChatThemeOption.fromId(_selectedId);
  bool get _hasChanged =>
      _selectedId != ChatThemeOption.fromId(widget.initialThemeId).id;

  Widget _buildPresetGrid({
    required BuildContext context,
    required ConvoPalette palette,
    required List<ChatThemeOption> options,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: options.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: AppSpacing.s12,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisExtent: 82,
      ),
      itemBuilder: (context, index) {
        final option = options[index];
        final isSelected = option.id == _selectedId;

        return InkWell(
          onTap: () => setState(() => _selectedId = option.id),
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? option.resolveForeground(context)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: option.resolveSwatchGradient(palette),
                        border: Border.all(
                          color: palette.cardBorder.withValues(alpha: 0.5),
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  if (option.isAnimated && !isSelected)
                    Positioned(
                      right: 1,
                      bottom: 1,
                      child: Container(
                        width: 17,
                        height: 17,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.cardBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: palette.cardBorder,
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 10,
                          color: option.resolveForeground(context),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.captionMuted.copyWith(
                  fontSize: 11.5,
                  color: isSelected
                      ? palette.textPrimary
                      : palette.sectionLabel,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = _selectedTheme;
    final accent = theme.resolveAccent(palette);
    final bubbleGradient = theme.resolveBubbleGradient(palette);

    return SafeArea(
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.s12,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.cardBorder,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Chat theme',
                        style: AppTextStyles.settingsTitle.copyWith(
                          color: palette.textPrimary,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (theme.isAnimated) ...[
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: theme.resolveForeground(context),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          theme.label,
                          style: AppTextStyles.toggleLabel.copyWith(
                            color: theme.resolveForeground(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Applies to outgoing bubbles and accents for everyone in this chat.',
                  style: AppTextStyles.settingsSubtitle.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // Live mini preview with animated surface support
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.background,
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    border: Border.all(color: palette.cardDivider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 230),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: palette.cardBg,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                              bottomRight: Radius.circular(16),
                              bottomLeft: Radius.circular(6),
                            ),
                            border: Border.all(color: palette.cardBorder),
                          ),
                          child: Text(
                            'Hey! What do you think of this look?',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: palette.textPrimary,
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 230),
                          child: AnimatedChatBubbleSurface(
                            effect: theme.effect,
                            color: bubbleGradient == null ? accent : null,
                            gradient: bubbleGradient,
                            gradientColors: theme.gradientColors,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                              bottomLeft: Radius.circular(16),
                              bottomRight: Radius.circular(6),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              child: Text(
                                'Looks clean for our chat with ${widget.peerName}!',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: Colors.white,
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'CLASSIC',
                  style: AppTextStyles.sectionHeader.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildPresetGrid(
                  context: context,
                  palette: palette,
                  options: ChatThemeOption.classicPresets,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Text(
                      'MOVING EFFECTS',
                      style: AppTextStyles.sectionHeader.copyWith(
                        color: palette.sectionLabel,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: palette.sectionLabel,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildPresetGrid(
                  context: context,
                  palette: palette,
                  options: ChatThemeOption.animatedPresets,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: AppSpacing.buttonHeight,
                  child: ElevatedButton(
                    onPressed: _hasChanged
                        ? () => Navigator.of(context).pop(_selectedId)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: palette.searchFill,
                      disabledForegroundColor: palette.textMuted,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.buttonRadius,
                        ),
                      ),
                    ),
                    child: Text(
                      _hasChanged ? 'Apply theme' : 'Current theme',
                      style: AppTextStyles.buttonLabel.copyWith(
                        color: _hasChanged ? Colors.white : palette.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
