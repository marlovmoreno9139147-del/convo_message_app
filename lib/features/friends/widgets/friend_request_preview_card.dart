import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../models/friend_request.dart';
import 'friend_request_card.dart';

class FriendRequestPreviewCard extends StatelessWidget {
  const FriendRequestPreviewCard({
    super.key,
    required this.requests,
    required this.busyRequestIds,
    required this.onViewAll,
    required this.onAccept,
    required this.onDecline,
  });

  final List<FriendRequest> requests;
  final Set<String> busyRequestIds;
  final VoidCallback onViewAll;
  final ValueChanged<FriendRequest> onAccept;
  final ValueChanged<FriendRequest> onDecline;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) return const SizedBox.shrink();

    final palette = context.palette;
    final preview = requests.first;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Friend Requests (${requests.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'View All',
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: palette.link,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FriendRequestRow(
            request: preview,
            isBusy: busyRequestIds.contains(preview.id),
            onAccept: () => onAccept(preview),
            onDecline: () => onDecline(preview),
            padding: const EdgeInsets.only(top: 2),
          ),
        ],
      ),
    );
  }
}
