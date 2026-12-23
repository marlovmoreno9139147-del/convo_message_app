import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';

/// Gallery-only "Add story" card matching the 2-column portrait story grid.
class AddStoryCard extends StatelessWidget {
  const AddStoryCard({super.key, this.userPhotoUrl, required this.onTap});

  final String? userPhotoUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(18);

    return Material(
      color: palette.cardBg,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: palette.cardBorder),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AppAvatar(
                    size: 56,
                    imageUrl: (userPhotoUrl?.trim().isNotEmpty == true)
                        ? userPhotoUrl
                        : null,
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.cardBg, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.add_photo_alternate_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Add story',
                textAlign: TextAlign.center,
                style: AppTextStyles.settingsTitle.copyWith(
                  color: palette.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Choose a photo',
                textAlign: TextAlign.center,
                style: AppTextStyles.captionMuted.copyWith(
                  color: palette.sectionLabel,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
