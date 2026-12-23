import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../profile/models/user_profile.dart';

class ChatRoomAppBar extends StatelessWidget {
  const ChatRoomAppBar({
    super.key,
    required this.peer,
    this.displayNameOverride,
    this.onBack,
    this.onHeaderTap,
    this.onInfoPressed,
    this.showInfoButton = true,
    this.trailing,
  });

  final UserProfile peer;
  final String? displayNameOverride;
  final VoidCallback? onBack;
  final VoidCallback? onHeaderTap;
  final VoidCallback? onInfoPressed;
  final bool showInfoButton;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final titleText =
        (displayNameOverride != null && displayNameOverride!.trim().isNotEmpty)
        ? displayNameOverride!.trim()
        : peer.displayName;
    final showOnline = peer.isOnline && peer.privacy.showOnlineStatus;
    final subtitle = showOnline
        ? 'Active now'
        : (peer.username.trim().isNotEmpty ? peer.handle : 'Convo user');
    final trailingWidget = trailing;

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
                    Expanded(
                      child: InkWell(
                        onTap: onHeaderTap,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              AppAvatar(
                                size: 38,
                                imageUrl: peer.hasPhoto ? peer.photoUrl : null,
                                badge: showOnline
                                    ? AppStatusDot(
                                        size: 11,
                                        ringColor: palette.topBarBg,
                                      )
                                    : null,
                                badgeRight: -1,
                                badgeBottom: -1,
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      titleText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.settingsTitle
                                          .copyWith(
                                            color: palette.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Text(
                                      subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.settingsSubtitle
                                          .copyWith(
                                            color: showOnline
                                                ? palette.success
                                                : palette.sectionLabel,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (trailingWidget != null)
                      trailingWidget
                    else if (showInfoButton) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: ChatInfoButton(onPressed: onInfoPressed),
                      ),
                    ],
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

class ChatInfoButton extends StatelessWidget {
  const ChatInfoButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDarkMode;

    final fillColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : palette.searchFill;
    final iconColor = isDark
        ? Colors.white.withValues(alpha: 0.78)
        : palette.textSecondary;

    return Tooltip(
      message: 'Chat info',
      child: Material(
        color: fillColor,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(Icons.more_horiz_rounded, size: 22, color: iconColor),
          ),
        ),
      ),
    );
  }
}
