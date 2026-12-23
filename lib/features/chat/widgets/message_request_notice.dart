import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_underlined_text_button.dart';
import '../../profile/models/user_profile.dart';

class MessageRequestNotice extends StatelessWidget {
  const MessageRequestNotice({
    super.key,
    required this.peer,
    required this.onAccept,
    required this.onDecline,
    required this.onBlock,
    this.isBusy = false,
  });

  final UserProfile peer;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onBlock;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: palette.cardBorder, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: context.isDarkMode ? 0.36 : 0.08,
            ),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppAvatar(
                    size: 48,
                    imageUrl: peer.hasPhoto ? peer.photoUrl : null,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    'Accept message from ${peer.displayName}?',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.emptyTitle.copyWith(
                      color: palette.textPrimary,
                      fontSize: 16.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'If you accept, you can continue chatting with '
                    '${peer.username.trim().isNotEmpty ? peer.handle : peer.displayName}. '
                    'This is separate from friend requests.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: isBusy ? null : onDecline,
                            style:
                                OutlinedButton.styleFrom(
                                  foregroundColor: palette.dangerText,
                                  disabledForegroundColor: palette.textMuted,
                                  side: BorderSide(
                                    color: isBusy
                                        ? palette.cardDivider
                                        : palette.dangerBorder,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.buttonRadius,
                                    ),
                                  ),
                                ).copyWith(
                                  overlayColor: WidgetStateProperty.all(
                                    palette.dangerPressedBg,
                                  ),
                                ),
                            child: Text(
                              'Decline',
                              style: AppTextStyles.toggleLabel.copyWith(
                                color: isBusy
                                    ? palette.textMuted
                                    : palette.dangerText,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: isBusy ? null : onAccept,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: palette.primary,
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
                            child: isBusy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Accept',
                                    style: AppTextStyles.buttonLabel.copyWith(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppUnderlinedTextButton(
                    label: 'Block ${peer.displayName}',
                    color: palette.textMuted,
                    fontSize: 12.5,
                    onPressed: isBusy ? null : onBlock,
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

class MessageRequestClosedNotice extends StatelessWidget {
  const MessageRequestClosedNotice({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.isBusy = false,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.cardBg,
        border: Border(top: BorderSide(color: palette.cardDivider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: palette.textMuted,
                      height: 1.35,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppUnderlinedTextButton(
                      label: isBusy ? 'Updating...' : actionLabel!,
                      color: palette.link,
                      fontSize: 13.5,
                      onPressed: isBusy ? null : onAction,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
