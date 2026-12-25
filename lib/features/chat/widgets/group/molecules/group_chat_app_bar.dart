import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../shared/widgets/atoms/app_avatar.dart';
import '../../../../../shared/widgets/atoms/app_status_dot.dart';
import '../../chat_room_app_bar.dart';

class GroupChatAppBar extends StatelessWidget {
  const GroupChatAppBar({
    super.key,
    required this.title,
    required this.memberCount,
    this.activeCount = 0,
    this.groupPhotoUrl,
    this.onBack,
    this.onHeaderTap,
    this.onInfoPressed,
  });

  final String title;
  final int memberCount;
  final int activeCount;
  final String? groupPhotoUrl;
  final VoidCallback? onBack;
  final VoidCallback? onHeaderTap;
  final VoidCallback? onInfoPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasPhoto = groupPhotoUrl != null && groupPhotoUrl!.trim().isNotEmpty;
    final hasActive = activeCount > 0;
    final subtitle = hasActive
        ? '$memberCount members · $activeCount active'
        : '$memberCount members';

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
                              if (hasPhoto)
                                AppAvatar(
                                  size: 38,
                                  imageUrl: groupPhotoUrl,
                                  badge: hasActive
                                      ? AppStatusDot(
                                          size: 11,
                                          ringColor: palette.topBarBg,
                                        )
                                      : null,
                                  badgeRight: -1,
                                  badgeBottom: -1,
                                )
                              else
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: palette.primary.withValues(
                                          alpha: context.isDarkMode
                                              ? 0.20
                                              : 0.14,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.groups_rounded,
                                        size: 20,
                                        color: palette.primary,
                                      ),
                                    ),
                                    if (hasActive)
                                      Positioned(
                                        right: -1,
                                        bottom: -1,
                                        child: AppStatusDot(
                                          size: 11,
                                          ringColor: palette.topBarBg,
                                        ),
                                      ),
                                  ],
                                ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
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
                                            color: hasActive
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
                    const SizedBox(width: AppSpacing.xs),
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: ChatInfoButton(onPressed: onInfoPressed),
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
