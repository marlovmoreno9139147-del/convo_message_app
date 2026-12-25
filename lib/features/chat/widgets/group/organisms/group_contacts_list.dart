import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../profile/models/user_profile.dart';
import '../molecules/group_member_tile.dart';

class GroupContactsList extends StatelessWidget {
  const GroupContactsList({
    super.key,
    required this.sectionTitle,
    required this.users,
    required this.selectedUids,
    required this.onToggleUser,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
    this.emptyTitle = 'No people found',
    this.emptySubtitle = 'Try searching with a different name or @username.',
  });

  final String sectionTitle;
  final List<UserProfile> users;
  final Set<String> selectedUids;
  final ValueChanged<UserProfile> onToggleUser;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final String emptyTitle;
  final String emptySubtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: palette.primary),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 38,
                color: palette.textMuted,
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Could not load contacts',
                style: AppTextStyles.emptyTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: AppTextStyles.emptySubtitle.copyWith(
                  color: palette.textMuted,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    'Try again',
                    style: AppTextStyles.chatTitle.copyWith(
                      color: palette.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (users.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_search_rounded,
                size: 40,
                color: palette.textMuted,
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                emptyTitle,
                style: AppTextStyles.emptyTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                emptySubtitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.emptySubtitle.copyWith(
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Text(
            sectionTitle,
            style: AppTextStyles.sectionHeader.copyWith(
              color: palette.sectionLabel,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: users.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              thickness: 1,
              indent: AppSpacing.lg + GroupMemberTile.avatarSize + AppSpacing.s12,
              endIndent: AppSpacing.lg,
              color: palette.cardDivider,
            ),
            itemBuilder: (context, index) {
              final user = users[index];
              return GroupMemberTile(
                key: ValueKey('gm_${user.uid}'),
                user: user,
                isSelected: selectedUids.contains(user.uid),
                onTap: () => onToggleUser(user),
              );
            },
          ),
        ),
      ],
    );
  }
}
