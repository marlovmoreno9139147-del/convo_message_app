import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../core/utils/presence_utils.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../profile/models/user_profile.dart';

class ChatRoomAppBar extends StatefulWidget {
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
  State<ChatRoomAppBar> createState() => _ChatRoomAppBarState();
}

class _ChatRoomAppBarState extends State<ChatRoomAppBar> {
  Timer? _presenceTimer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant ChatRoomAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.peer.privacy.showOnlineStatus !=
        widget.peer.privacy.showOnlineStatus) {
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _presenceTimer?.cancel();
    super.dispose();
  }

  void _syncTimer() {
    _presenceTimer?.cancel();
    _presenceTimer = null;
    if (widget.peer.privacy.showOnlineStatus) {
      _presenceTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final peer = widget.peer;
    final titleText =
        (widget.displayNameOverride != null &&
            widget.displayNameOverride!.trim().isNotEmpty)
        ? widget.displayNameOverride!.trim()
        : peer.displayName;
    final showOnline = peer.isVisibleOnline;
    final subtitle = formatActiveStatus(
      isOnline: peer.isOnline,
      showOnlineStatus: peer.privacy.showOnlineStatus,
      lastSeen: peer.lastSeen,
      fallback: peer.username.trim().isNotEmpty ? peer.handle : 'Convo user',
    );
    final trailingWidget = widget.trailing;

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
                          widget.onBack ?? () => Navigator.of(context).maybePop(),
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
                        onTap: widget.onHeaderTap,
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
                    else if (widget.showInfoButton) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: ChatInfoButton(onPressed: widget.onInfoPressed),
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
