import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../../../shared/utils/app_snackbar.dart';
import '../../../../shared/widgets/atoms/app_avatar.dart';
import '../../models/story_item.dart';
import '../../services/friends_service.dart';
import '../friend_time_formatter.dart';

/// Organism: bottom sheet listing friends whose stories are muted so the
/// viewer can unmute them at any time.
class MutedStoriesSheet extends StatefulWidget {
  const MutedStoriesSheet({super.key, required this.friendsService});

  final FriendsService friendsService;

  static Future<void> show(
    BuildContext context, {
    required FriendsService friendsService,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (_) => MutedStoriesSheet(friendsService: friendsService),
    );
  }

  @override
  State<MutedStoriesSheet> createState() => _MutedStoriesSheetState();
}

class _MutedStoriesSheetState extends State<MutedStoriesSheet> {
  late final Stream<List<MutedStoryUser>> _mutedStream;
  final Set<String> _busyUids = <String>{};

  @override
  void initState() {
    super.initState();
    _mutedStream = widget.friendsService.streamMutedStoryUsers();
  }

  Future<void> _handleUnmute(MutedStoryUser user) async {
    if (_busyUids.contains(user.uid)) return;
    setState(() => _busyUids.add(user.uid));
    try {
      await widget.friendsService.unmuteStoryAuthor(user.uid);
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        "${firstNameOf(user.displayName)}'s stories are unmuted.",
      );
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not unmute stories.');
    } finally {
      if (mounted) {
        setState(() => _busyUids.remove(user.uid));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.65;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, minHeight: 220),
        child: StreamBuilder<List<MutedStoryUser>>(
          stream: _mutedStream,
          builder: (context, snapshot) {
            final users = snapshot.data ?? const <MutedStoryUser>[];

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.s12),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.cardBorder,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Muted stories (${users.length})',
                        style: AppTextStyles.settingsTitle.copyWith(
                          color: palette.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'You will not see stories from these people until you unmute them.',
                        style: AppTextStyles.settingsSubtitle.copyWith(
                          color: palette.sectionLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: palette.cardDivider),
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Center(
                      child: CircularProgressIndicator(color: palette.primary),
                    ),
                  )
                else if (users.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xl,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          size: 36,
                          color: palette.textMuted,
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          'No muted stories',
                          style: AppTextStyles.emptyTitle.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'All of your friends\' stories are currently visible.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.emptySubtitle.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      itemCount: users.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: 1,
                        indent: AppSpacing.lg + 44 + AppSpacing.s12,
                        endIndent: AppSpacing.lg,
                        color: palette.cardDivider,
                      ),
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final isBusy = _busyUids.contains(user.uid);
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              AppAvatar(
                                size: 44,
                                imageUrl: user.hasPhoto ? user.photoUrl : null,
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
                                      style: AppTextStyles.chatTitle.copyWith(
                                        color: palette.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (user.mutedAt != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        'Muted ${formatRelativeTime(user.mutedAt)}',
                                        style: AppTextStyles.chatSubtitle
                                            .copyWith(
                                              color: palette.sectionLabel,
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              SizedBox(
                                height: 34,
                                child: OutlinedButton(
                                  onPressed: isBusy
                                      ? null
                                      : () => _handleUnmute(user),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: palette.primary,
                                    side: BorderSide(color: palette.primary),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.s12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: isBusy
                                      ? SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: palette.primary,
                                          ),
                                        )
                                      : Text(
                                          'Unmute',
                                          style: AppTextStyles.toggleLabel
                                              .copyWith(
                                                color: palette.primary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
