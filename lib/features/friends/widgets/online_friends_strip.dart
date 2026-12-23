import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../models/friend_entry.dart';
import 'friend_time_formatter.dart';

class OnlineFriendItem {
  const OnlineFriendItem({required this.entry, required this.presence});

  final FriendEntry entry;
  final FriendPresence presence;

  String get displayName => presence.displayName.trim().isNotEmpty
      ? presence.displayName
      : entry.displayName;

  String? get photoUrl => presence.hasPhoto
      ? presence.photoUrl
      : (entry.hasPhoto ? entry.photoUrl : null);
}

class OnlineFriendsStrip extends StatelessWidget {
  const OnlineFriendsStrip({
    super.key,
    required this.items,
    required this.onFriendTap,
  });

  final List<OnlineFriendItem> items;
  final ValueChanged<FriendEntry> onFriendTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            'Online Now (${items.length})',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s12),
            itemBuilder: (context, index) {
              final item = items[index];
              final firstName = firstNameOf(item.displayName);

              return SizedBox(
                width: 68,
                child: InkWell(
                  onTap: () => onFriendTap(item.entry),
                  borderRadius: BorderRadius.circular(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppAvatar(
                        size: 58,
                        imageUrl: item.photoUrl,
                        badge: AppStatusDot(
                          size: 15,
                          ringWidth: 2.5,
                          ringColor: palette.background,
                        ),
                        badgeRight: 1,
                        badgeBottom: 1,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        firstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.captionMuted.copyWith(
                          color: palette.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
