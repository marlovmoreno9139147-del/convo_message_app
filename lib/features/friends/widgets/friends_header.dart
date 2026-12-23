import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';

class FriendsHeader extends StatelessWidget {
  const FriendsHeader({super.key, this.userPhotoUrl, this.onProfileTap});

  final String? userPhotoUrl;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.s12,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Image.asset(
            AppAssets.logo,
            width: 34,
            height: 34,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Convo',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.profileName.copyWith(
                color: palette.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Tooltip(
            message: 'Profile',
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onProfileTap,
                child: AppAvatar(
                  size: 38,
                  imageUrl: (userPhotoUrl?.trim().isNotEmpty == true)
                      ? userPhotoUrl
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
