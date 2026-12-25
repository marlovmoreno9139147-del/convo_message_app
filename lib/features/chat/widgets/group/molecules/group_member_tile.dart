import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../core/utils/presence_utils.dart';
import '../../../../../shared/widgets/atoms/app_avatar.dart';
import '../../../../../shared/widgets/atoms/app_status_dot.dart';
import '../../../../profile/models/user_profile.dart';
import '../atoms/group_selection_checkbox.dart';

class GroupMemberTile extends StatelessWidget {
  const GroupMemberTile({
    super.key,
    required this.user,
    required this.isSelected,
    required this.onTap,
  });

  static const double avatarSize = 46;

  final UserProfile user;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isOnline = user.isVisibleOnline;
    final hasLastSeen =
        user.privacy.showOnlineStatus && (isOnline || user.lastSeen != null);
    final statusLabel = hasLastSeen
        ? formatActiveStatus(
            isOnline: user.isOnline,
            showOnlineStatus: user.privacy.showOnlineStatus,
            lastSeen: user.lastSeen,
            fallback: '',
          )
        : '';

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        color: isSelected
            ? palette.primary.withValues(alpha: context.isDarkMode ? 0.07 : 0.05)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 12,
        ),
        child: Row(
          children: [
            AppAvatar(
              size: avatarSize,
              imageUrl: user.hasPhoto ? user.photoUrl : null,
              badge: isOnline
                  ? AppStatusDot(
                      size: 12,
                      ringWidth: 2,
                      ringColor: palette.background,
                    )
                  : null,
              badgeRight: 0,
              badgeBottom: 0,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (user.username.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      user.handle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.settingsSubtitle.copyWith(
                        color: palette.sectionLabel,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (statusLabel.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isOnline) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: palette.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    statusLabel,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 11.5,
                      color: isOnline ? palette.success : palette.textMuted,
                      fontWeight: isOnline ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(width: AppSpacing.s12),
            GroupSelectionCheckbox(isSelected: isSelected),
          ],
        ),
      ),
    );
  }
}
