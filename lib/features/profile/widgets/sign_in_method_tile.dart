import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

class SignInMethodTile extends StatelessWidget {
  const SignInMethodTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isConnected,
    this.isBusy = false,
    this.canUnlink = false,
    this.connectLabel = 'Connect',
    this.onConnect,
    this.onUnlink,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final bool isConnected;
  final bool isBusy;
  final bool canUnlink;
  final String connectLabel;
  final VoidCallback? onConnect;
  final VoidCallback? onUnlink;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 13,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.cardDivider),
            ),
            child: Center(child: icon),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.settingsTitle),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsSubtitle,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (isBusy)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            )
          else if (isConnected && canUnlink && onUnlink != null)
            TextButton(
              onPressed: onUnlink,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.dangerText,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                'Unlink',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: AppColors.dangerText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else if (isConnected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                'Connected',
                style: AppTextStyles.toggleLabel.copyWith(
                  fontSize: 11.5,
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else if (onConnect != null)
            TextButton(
              onPressed: onConnect,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.link,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                connectLabel,
                style: AppTextStyles.toggleLabel.copyWith(
                  color: AppColors.link,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
