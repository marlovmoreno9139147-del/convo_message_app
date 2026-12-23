import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../models/friend_request.dart';
import 'friend_time_formatter.dart';

class FriendRequestRow extends StatelessWidget {
  const FriendRequestRow({
    super.key,
    required this.request,
    required this.isBusy,
    required this.onAccept,
    required this.onDecline,
    this.padding = const EdgeInsets.symmetric(vertical: 6),
  });

  final FriendRequest request;
  final bool isBusy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final sender = request.fromUser;

    return Padding(
      padding: padding,
      child: Row(
        children: [
          AppAvatar(
            size: 46,
            imageUrl: sender.hasPhoto ? sender.photoUrl : null,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sender.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatRelativeTime(request.createdAt, longPrefix: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionMuted.copyWith(
                    color: palette.sectionLabel,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: isBusy ? null : onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: palette.searchFill,
                disabledForegroundColor: palette.textMuted,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const StadiumBorder(),
              ),
              child: isBusy
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Accept',
                      style: AppTextStyles.toggleLabel.copyWith(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            height: 36,
            child: OutlinedButton(
              onPressed: isBusy ? null : onDecline,
              style:
                  OutlinedButton.styleFrom(
                    foregroundColor: palette.dangerText,
                    disabledForegroundColor: palette.textMuted,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: isBusy
                          ? palette.cardDivider
                          : palette.dangerBorder,
                    ),
                    shape: const StadiumBorder(),
                  ).copyWith(
                    overlayColor: WidgetStateProperty.all(
                      palette.dangerPressedBg,
                    ),
                  ),
              child: Text(
                'Decline',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: isBusy ? palette.textMuted : palette.dangerText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OutgoingFriendRequestRow extends StatelessWidget {
  const OutgoingFriendRequestRow({
    super.key,
    required this.request,
    required this.isBusy,
    required this.onCancel,
  });

  final FriendRequest request;
  final bool isBusy;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final recipient = request.toUser;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      child: Row(
        children: [
          AppAvatar(
            size: 44,
            imageUrl: recipient.hasPhoto ? recipient.photoUrl : null,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipient.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sent ${formatRelativeTime(request.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.captionMuted.copyWith(
                    color: palette.sectionLabel,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            height: 34,
            child: OutlinedButton(
              onPressed: isBusy ? null : onCancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.textSecondary,
                disabledForegroundColor: palette.textMuted,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(color: palette.cardBorder),
                shape: const StadiumBorder(),
              ),
              child: Text(
                isBusy ? '...' : 'Cancel',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: isBusy ? palette.textMuted : palette.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
