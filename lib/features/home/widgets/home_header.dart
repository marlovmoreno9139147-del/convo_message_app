import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_brand_mark.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    this.profilePhotoUrl,
    required this.onProfileTap,
  });

  final String? profilePhotoUrl;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const AppBrandMark(logoSize: 34),
        AppAvatar(
          size: AppSpacing.avatarSm,
          imageUrl: profilePhotoUrl,
          onTap: onProfileTap,
        ),
      ],
    );
  }
}
