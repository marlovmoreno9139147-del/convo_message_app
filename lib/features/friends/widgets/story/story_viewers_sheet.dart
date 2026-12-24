import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/convo_palette.dart';
import '../../models/friend_entry.dart';
import '../../models/story_item.dart';
import '../../services/friends_service.dart';
import '../friend_time_formatter.dart';
import 'atoms/story_reaction_badge.dart';
import 'story_viewer_row.dart';

/// Organism: bottom sheet allowing a story author to monitor viewers and
/// reactions in real time, with reaction filter chips and manual delete.
class StoryViewersSheet extends StatefulWidget {
  const StoryViewersSheet({
    super.key,
    required this.initialStory,
    required this.friendsService,
    this.onDeleteTap,
  });

  final StoryItem initialStory;
  final FriendsService friendsService;
  final VoidCallback? onDeleteTap;

  static Future<void> show(
    BuildContext context, {
    required StoryItem story,
    required FriendsService friendsService,
    VoidCallback? onDeleteTap,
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
      builder: (_) => StoryViewersSheet(
        initialStory: story,
        friendsService: friendsService,
        onDeleteTap: onDeleteTap,
      ),
    );
  }

  @override
  State<StoryViewersSheet> createState() => _StoryViewersSheetState();
}

class _StoryViewersSheetState extends State<StoryViewersSheet> {
  late final Stream<StoryItem?> _storyStream;
  StreamSubscription<StoryItem?>? _storySub;
  StreamSubscription<Map<String, FriendPresence>>? _profilesSub;

  String _trackedKey = '';
  Map<String, FriendPresence> _profilesMap = const <String, FriendPresence>{};
  StoryReactionType? _selectedReactionFilter;

  @override
  void initState() {
    super.initState();
    _storyStream = widget.friendsService.streamStory(widget.initialStory.id);
    _syncProfilesForStory(widget.initialStory);
    _storySub = _storyStream.listen((story) {
      if (story != null) {
        _syncProfilesForStory(story);
      }
    });
  }

  @override
  void dispose() {
    _storySub?.cancel();
    _profilesSub?.cancel();
    super.dispose();
  }

  List<String> _allViewerUids(StoryItem story) {
    final uids = <String>{
      ...story.nonAuthorViewerUids,
      ...story.reactions.keys.where((uid) => uid != story.authorUid),
    };
    return uids.toList()..sort();
  }

  void _syncProfilesForStory(StoryItem story) {
    final sorted = _allViewerUids(story);
    final key = sorted.join(',');
    if (key == _trackedKey) return;

    _trackedKey = key;
    _profilesSub?.cancel();

    if (sorted.isEmpty) {
      if (mounted) {
        setState(() => _profilesMap = const <String, FriendPresence>{});
      }
      return;
    }

    _profilesSub = widget.friendsService
        .streamProfilesMap(sorted)
        .listen(
          (map) {
            if (!mounted) return;
            setState(() => _profilesMap = map);
          },
          onError: (_) {
            // Keep existing profile snapshots on transient stream error.
          },
        );
  }

  List<StoryViewerEntry> _buildEntries(StoryItem story) {
    final uids = _allViewerUids(story);
    final entries = <StoryViewerEntry>[];

    for (final uid in uids) {
      final profile = _profilesMap[uid];
      final reaction = story.reactionFor(uid);
      if (_selectedReactionFilter != null &&
          reaction != _selectedReactionFilter) {
        continue;
      }

      entries.add(
        StoryViewerEntry(
          uid: uid,
          displayName: (profile?.displayName.trim().isNotEmpty == true)
              ? profile!.displayName
              : 'Convo User',
          username: profile?.username ?? '',
          photoUrl: profile?.photoUrl ?? '',
          viewedAt: story.viewedAtBy[uid],
          reaction: reaction,
        ),
      );
    }

    entries.sort((a, b) {
      final aHasReaction = a.reaction != null;
      final bHasReaction = b.reaction != null;
      if (aHasReaction != bHasReaction) return aHasReaction ? -1 : 1;
      final left = a.viewedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.viewedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final timeCmp = right.compareTo(left);
      if (timeCmp != 0) return timeCmp;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, minHeight: 280),
        child: StreamBuilder<StoryItem?>(
          stream: _storyStream,
          initialData: widget.initialStory,
          builder: (context, snapshot) {
            final story = snapshot.data ?? widget.initialStory;
            final counts = story.reactionCounts;
            final totalViewers = _allViewerUids(story).length;
            final entries = _buildEntries(story);

            final sortedReactions = counts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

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
                    AppSpacing.sm,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Story viewers ($totalViewers)',
                              style: AppTextStyles.settingsTitle.copyWith(
                                color: palette.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatStoryExpiry(story.effectiveExpiresAt),
                              style: AppTextStyles.settingsSubtitle.copyWith(
                                color: palette.sectionLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.onDeleteTap != null)
                        IconButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onDeleteTap!();
                          },
                          tooltip: 'Delete story',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: palette.dangerText,
                          ),
                        ),
                    ],
                  ),
                ),
                if (sortedReactions.isNotEmpty) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Row(
                      children: [
                        StoryReactionCountChip(
                          label: 'All ($totalViewers)',
                          isSelected: _selectedReactionFilter == null,
                          onTap: () =>
                              setState(() => _selectedReactionFilter = null),
                        ),
                        for (final entry in sortedReactions) ...[
                          const SizedBox(width: AppSpacing.sm),
                          StoryReactionCountChip(
                            emoji: entry.key.emoji,
                            label: '${entry.value}',
                            isSelected: _selectedReactionFilter == entry.key,
                            onTap: () => setState(() {
                              _selectedReactionFilter =
                                  _selectedReactionFilter == entry.key
                                  ? null
                                  : entry.key;
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Divider(height: 1, thickness: 1, color: palette.cardDivider),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xl,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _selectedReactionFilter != null
                              ? Icons.mood_outlined
                              : Icons.visibility_outlined,
                          size: 36,
                          color: palette.textMuted,
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          _selectedReactionFilter != null
                              ? 'No ${_selectedReactionFilter!.label.toLowerCase()} reactions yet'
                              : 'No viewers yet',
                          style: AppTextStyles.emptyTitle.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _selectedReactionFilter != null
                              ? 'Switch back to All to see everyone who viewed your story.'
                              : 'Friends who view or react to your story will show up here.',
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
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: 1,
                        indent: AppSpacing.lg + 46 + AppSpacing.s12,
                        endIndent: AppSpacing.lg,
                        color: palette.cardDivider,
                      ),
                      itemBuilder: (context, index) {
                        return StoryViewerRow(
                          key: ValueKey(entries[index].uid),
                          entry: entries[index],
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
