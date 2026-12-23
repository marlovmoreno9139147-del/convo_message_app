import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../profile/models/user_profile.dart';

class RecipientTile extends StatelessWidget {
  const RecipientTile({
    super.key,
    required this.user,
    required this.onTap,
    this.trailing,
  });

  static const double avatarSize = 46;

  final UserProfile user;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final showOnline = user.isOnline && user.privacy.showOnlineStatus;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 12,
        ),
        child: Row(
          children: [
            AppAvatar(
              size: avatarSize,
              imageUrl: user.hasPhoto ? user.photoUrl : null,
              badge: showOnline
                  ? AppStatusDot(ringColor: palette.background)
                  : null,
              badgeRight: 0,
              badgeBottom: 0,
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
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
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: palette.chevron,
                ),
          ],
        ),
      ),
    );
  }
}
