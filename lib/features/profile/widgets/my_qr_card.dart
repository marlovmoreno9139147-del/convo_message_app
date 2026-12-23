import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';

class MyQrCard extends StatelessWidget {
  const MyQrCard({
    super.key,
    required this.displayName,
    required this.handle,
    required this.qrData,
    this.photoUrl,
  });

  final String displayName;
  final String handle;
  final String qrData;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius + 6),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppAvatar(size: AppSpacing.avatarLg, imageUrl: photoUrl),
          const SizedBox(height: AppSpacing.s12),
          Text(
            displayName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.profileName.copyWith(
              color: palette.textPrimary,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            handle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.profileHandle.copyWith(
              color: palette.sectionLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Keep high-contrast white quiet zone in both Light and Dark mode
          // so other devices can scan quickly.
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.cardDivider),
            ),
            child: QrImageView(
              data: qrData,
              version: QrVersions.auto,
              size: 208,
              gapless: true,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF0F172A),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Friends can scan this code to find your profile on Convo.',
            textAlign: TextAlign.center,
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
