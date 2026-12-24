import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_filter_chip.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../models/friend_entry.dart';
import '../models/friend_request.dart';
import '../models/story_item.dart';
import '../services/friends_service.dart';
import '../widgets/add_story_card.dart';
import '../widgets/friend_list_tile.dart';
import '../widgets/friend_request_card.dart';
import '../widgets/friend_request_preview_card.dart';
import '../widgets/friend_time_formatter.dart';
import '../widgets/friends_header.dart';
import '../widgets/friends_status_view.dart';
import '../widgets/online_friends_strip.dart';
import '../widgets/story/muted_stories_sheet.dart';
import '../widgets/story/story_viewers_sheet.dart';
import '../widgets/story_grid_card.dart';
import 'create_story_screen.dart';
import 'find_friends_screen.dart';
import 'story_viewer_screen.dart';

enum _FriendsFilterTab { all, online, requests }

/// Main Friends page: accepted friends, live online monitoring, friend
/// requests, and image-only 24-hour friend stories.
///
/// Designed to live inside your shell scaffold beneath the floating bottom
/// navigation bar (`bottomNavigationClearance` keeps trailing items scrollable).
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({
    super.key,
    this.onProfileTap,
    this.onQrTap,
    this.onAddStoryTap,
    this.bottomNavigationClearance = 112,
  });

  final VoidCallback? onProfileTap;
  final VoidCallback? onQrTap;

  /// Hook for your gallery-only image story creation screen (`ImageSource.gallery`).
  final VoidCallback? onAddStoryTap;

  final double bottomNavigationClearance;

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final FriendsService _friendsService = FriendsService();
  final ProfileService _profileService = ProfileService();
  final TextEditingController _searchController = TextEditingController();

  late final String? _currentUid;
  late final Stream<UserProfile?>? _myProfileStream;
  late final Stream<List<FriendEntry>> _friendsStream;
  late final Stream<Set<String>> _blockedUidsStream;
  late final Stream<Set<String>> _mutedStoryUidsStream;
  late final Stream<List<FriendRequest>> _incomingRequestsStream;
  late final Stream<List<FriendRequest>> _outgoingRequestsStream;
  late final Stream<List<StoryItem>> _storiesStream;

  StreamSubscription<List<FriendEntry>>? _friendsSub;
  StreamSubscription<Map<String, FriendPresence>>? _presenceSub;

  String _trackedPresenceKey = '';
  Map<String, FriendPresence> _presenceMap = const <String, FriendPresence>{};

  _FriendsFilterTab _activeTab = _FriendsFilterTab.all;
  String _query = '';
  final Set<String> _busyRequestIds = <String>{};

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _myProfileStream = _currentUid != null
        ? _profileService.streamProfile(_currentUid)
        : null;
    _friendsStream = _friendsService.streamFriends();
    _blockedUidsStream = _friendsService.streamBlockedUids();
    _mutedStoryUidsStream = _friendsService.streamMutedStoryUids();
    _incomingRequestsStream = _friendsService.streamIncomingRequests();
    _outgoingRequestsStream = _friendsService.streamOutgoingRequests();
    _storiesStream = _friendsService.streamActiveStories();

    _friendsSub = _friendsStream.listen(_syncPresenceListener);
    _friendsService.cleanupExpiredOwnStories();
  }

  @override
  void dispose() {
    _friendsSub?.cancel();
    _presenceSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _syncPresenceListener(List<FriendEntry> friends) {
    final sortedIds = friends.map((f) => f.uid).toSet().toList()..sort();
    final key = sortedIds.join(',');
    if (key == _trackedPresenceKey) return;

    _trackedPresenceKey = key;
    _presenceSub?.cancel();

    if (sortedIds.isEmpty) {
      if (mounted) {
        setState(() => _presenceMap = const <String, FriendPresence>{});
      }
      return;
    }

    _presenceSub = _friendsService
        .streamProfilesMap(sortedIds)
        .listen(
          (map) {
            if (!mounted) return;
            setState(() => _presenceMap = map);
          },
          onError: (_) {
            // Keep last known map on transient stream errors.
          },
        );
  }

  void _openFindFriends(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const FindFriendsScreen()));
  }

  Widget _buildAddFriendsLink(ConvoPalette palette) {
    return TextButton.icon(
      onPressed: () => _openFindFriends(context),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 2,
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(Icons.person_add_alt_1_rounded, size: 16, color: palette.link),
      label: Text(
        'Add friends',
        style: AppTextStyles.toggleLabel.copyWith(
          color: palette.link,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  bool _matchesQuery(String text) {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    return text.toLowerCase().contains(needle);
  }

  bool _matchesFriend(FriendEntry entry) {
    final presence = _presenceMap[entry.uid];
    return _matchesQuery(entry.displayName) ||
        _matchesQuery(entry.username) ||
        (presence != null &&
            (_matchesQuery(presence.displayName) ||
                _matchesQuery(presence.username)));
  }

  List<StoryGroup> _groupStories({
    required List<StoryItem> allStories,
    required Set<String> friendUids,
    required Set<String> blockedUids,
    required Set<String> mutedStoryUids,
  }) {
    final uid = _currentUid;
    final byAuthor = <String, List<StoryItem>>{};

    for (final story in allStories) {
      if (blockedUids.contains(story.authorUid)) continue;
      final isMine = uid != null && story.authorUid == uid;
      if (!isMine && mutedStoryUids.contains(story.authorUid)) continue;
      if (!isMine && !friendUids.contains(story.authorUid)) continue;
      if (!isMine && !_matchesQuery(story.authorName)) continue;

      byAuthor.putIfAbsent(story.authorUid, () => <StoryItem>[]).add(story);
    }

    final groups = <StoryGroup>[];
    byAuthor.forEach((authorUid, items) {
      final isMine = uid != null && authorUid == uid;
      final presence = _presenceMap[authorUid];
      final latest = items.last;
      final hasUnseen =
          !isMine && uid != null && items.any((item) => !item.isViewedBy(uid));

      groups.add(
        StoryGroup(
          authorUid: authorUid,
          authorName: (presence?.displayName.trim().isNotEmpty == true)
              ? presence!.displayName
              : latest.authorName,
          authorPhotoUrl: (presence?.hasPhoto == true)
              ? presence!.photoUrl
              : latest.authorPhotoUrl,
          stories: items,
          isMine: isMine,
          hasUnseen: hasUnseen,
        ),
      );
    });

    // Keep your story first, then unseen stories, then most recent.
    groups.sort((a, b) {
      if (a.isMine != b.isMine) return a.isMine ? -1 : 1;
      if (a.hasUnseen != b.hasUnseen) return a.hasUnseen ? -1 : 1;
      final left = a.latest.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right =
          b.latest.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });

    return groups;
  }

  Future<void> _openChatWithFriend(FriendEntry friend) async {
    try {
      final profile = await _profileService
          .streamProfile(friend.uid)
          .first
          .timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (profile == null) {
        AppSnackBar.showError(context, 'This profile is no longer available.');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ChatRoomScreen(peer: profile)),
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not open chat right now.');
    }
  }

  Future<void> _handleAcceptRequest(FriendRequest request) async {
    if (_busyRequestIds.contains(request.id)) return;
    setState(() => _busyRequestIds.add(request.id));
    try {
      await _friendsService.acceptFriendRequest(request);
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'You are now friends with ${request.fromUser.displayName}.',
      );
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not accept friend request.');
    } finally {
      if (mounted) setState(() => _busyRequestIds.remove(request.id));
    }
  }

  Future<void> _handleDeclineRequest(FriendRequest request) async {
    if (_busyRequestIds.contains(request.id)) return;
    setState(() => _busyRequestIds.add(request.id));
    try {
      await _friendsService.declineFriendRequest(request);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Friend request declined.');
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not decline friend request.');
    } finally {
      if (mounted) setState(() => _busyRequestIds.remove(request.id));
    }
  }

  Future<void> _handleCancelOutgoing(FriendRequest request) async {
    if (_busyRequestIds.contains(request.id)) return;
    setState(() => _busyRequestIds.add(request.id));
    try {
      await _friendsService.cancelFriendRequest(request);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Friend request canceled.');
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not cancel request.');
    } finally {
      if (mounted) setState(() => _busyRequestIds.remove(request.id));
    }
  }

  Future<void> _confirmRemoveFriend(FriendEntry friend) async {
    final name = _presenceMap[friend.uid]?.displayName ?? friend.displayName;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;
        return AlertDialog(
          backgroundColor: palette.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: BorderSide(color: palette.cardBorder),
          ),
          title: Text(
            'Remove $name?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'They will be removed from your friends list and will no longer see your future stories.',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Remove',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.dangerText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    try {
      await _friendsService.removeFriend(friend.uid);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, '$name removed from friends.');
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not remove friend.');
    }
  }

  void _openStoryViewer(StoryGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) =>
            StoryViewerScreen(group: group, friendsService: _friendsService),
      ),
    );
  }

  void _handleAddStory() {
    if (widget.onAddStoryTap != null) {
      widget.onAddStoryTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreateStoryScreen(friendsService: _friendsService),
      ),
    );
  }

  void _openMutedStoriesSheet() {
    MutedStoriesSheet.show(context, friendsService: _friendsService);
  }

  Future<void> _confirmMuteStoryAuthor(StoryGroup group) async {
    final firstName = firstNameOf(group.authorName);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;
        return AlertDialog(
          backgroundColor: palette.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: BorderSide(color: palette.cardBorder),
          ),
          title: Text(
            "Mute $firstName's stories?",
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            "You won't see ${group.authorName}'s stories in your Stories feed until you unmute them.",
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Mute',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.dangerText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    try {
      await _friendsService.muteStoryAuthor(
        authorUid: group.authorUid,
        displayName: group.authorName,
        photoUrl: group.authorPhotoUrl,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, "$firstName's stories are muted.");
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not mute stories.');
    }
  }

  void _showFriendOptionsSheet(FriendEntry friend) {
    final palette = context.palette;
    final name = _presenceMap[friend.uid]?.displayName ?? friend.displayName;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.s12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.cardBorder,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: Icon(
                Icons.chat_bubble_outline_rounded,
                color: palette.textPrimary,
              ),
              title: Text(
                'Message ${firstNameOf(name)}',
                style: AppTextStyles.settingsTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openChatWithFriend(friend);
              },
            ),
            ListTile(
              leading: Icon(
                Icons.person_remove_outlined,
                color: palette.dangerText,
              ),
              title: Text(
                'Remove friend',
                style: AppTextStyles.settingsTitle.copyWith(
                  color: palette.dangerText,
                ),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _confirmRemoveFriend(friend);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  void _showStoryOptionsSheet(StoryGroup group, List<FriendEntry> friends) {
    final palette = context.palette;
    FriendEntry? friendMatch;
    if (!group.isMine) {
      for (final f in friends) {
        if (f.uid == group.authorUid) {
          friendMatch = f;
          break;
        }
      }
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.s12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.cardBorder,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: Icon(
                Icons.visibility_outlined,
                color: palette.textPrimary,
              ),
              title: Text(
                'View story',
                style: AppTextStyles.settingsTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openStoryViewer(group);
              },
            ),
            if (group.isMine) ...[
              ListTile(
                leading: Icon(
                  Icons.people_outline_rounded,
                  color: palette.textPrimary,
                ),
                title: Text(
                  'Viewers (${group.latest.totalViews})',
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  StoryViewersSheet.show(
                    context,
                    story: group.latest,
                    friendsService: _friendsService,
                    onDeleteTap: () async {
                      try {
                        await _friendsService.deleteStory(group.latest.id);
                        if (!mounted) return;
                        AppSnackBar.showSuccess(context, 'Story deleted.');
                      } on FriendsFailure catch (e) {
                        if (!mounted) return;
                        AppSnackBar.showError(context, e.message);
                      }
                    },
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: palette.dangerText,
                ),
                title: Text(
                  'Delete latest story',
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.dangerText,
                  ),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  try {
                    await _friendsService.deleteStory(group.latest.id);
                    if (!mounted) return;
                    AppSnackBar.showSuccess(context, 'Story deleted.');
                  } on FriendsFailure catch (e) {
                    if (!mounted) return;
                    AppSnackBar.showError(context, e.message);
                  }
                },
              ),
            ] else ...[
              ListTile(
                leading: Icon(
                  Icons.notifications_off_outlined,
                  color: palette.textPrimary,
                ),
                title: Text(
                  "Mute ${firstNameOf(group.authorName)}'s stories",
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _confirmMuteStoryAuthor(group);
                },
              ),
              if (friendMatch != null) ...[
                ListTile(
                  leading: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: palette.textPrimary,
                  ),
                  title: Text(
                    'Message ${firstNameOf(group.authorName)}',
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openChatWithFriend(friendMatch!);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.person_remove_outlined,
                    color: palette.dangerText,
                  ),
                  title: Text(
                    'Remove friend',
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.dangerText,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _confirmRemoveFriend(friendMatch!);
                  },
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendsCard({
    required ConvoPalette palette,
    required List<FriendEntry> friends,
  }) {
    final radius = BorderRadius.circular(AppSpacing.cardRadius);
    return Container(
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: radius,
        border: Border.all(color: palette.cardBorder),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: [
              for (int i = 0; i < friends.length; i++) ...[
                FriendListTile(
                  key: ValueKey(friends[i].uid),
                  entry: friends[i],
                  presence: _presenceMap[friends[i].uid],
                  onMessageTap: () => _openChatWithFriend(friends[i]),
                  onMoreTap: () => _showFriendOptionsSheet(friends[i]),
                ),
                if (i < friends.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: AppSpacing.md + 46 + AppSpacing.s12,
                    endIndent: AppSpacing.md,
                    color: palette.cardDivider,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAllTabContent({
    required ConvoPalette palette,
    required String? userPhotoUrl,
    required List<FriendEntry> allFriends,
    required List<FriendEntry> filteredFriends,
    required List<OnlineFriendItem> onlineItems,
    required List<FriendRequest> incomingRequests,
    required List<StoryGroup> storyGroups,
    required int mutedStoryCount,
  }) {
    final hasQuery = _query.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (incomingRequests.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: FriendRequestPreviewCard(
              requests: incomingRequests,
              busyRequestIds: _busyRequestIds,
              onViewAll: () =>
                  setState(() => _activeTab = _FriendsFilterTab.requests),
              onAccept: _handleAcceptRequest,
              onDecline: _handleDeclineRequest,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (onlineItems.isNotEmpty) ...[
          OnlineFriendsStrip(
            items: onlineItems,
            onFriendTap: _openChatWithFriend,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Stories (${storyGroups.length})',
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (mutedStoryCount > 0) ...[
                TextButton.icon(
                  onPressed: _openMutedStoriesSheet,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.notifications_off_outlined,
                    size: 15,
                    color: palette.sectionLabel,
                  ),
                  label: Text(
                    'Muted ($mutedStoryCount)',
                    style: AppTextStyles.toggleLabel.copyWith(
                      color: palette.sectionLabel,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              TextButton.icon(
                onPressed: _handleAddStory,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(Icons.add_rounded, size: 18, color: palette.link),
                label: Text(
                  'Add story',
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: palette.link,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: storyGroups.length + (hasQuery ? 0 : 1),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.s12,
              crossAxisSpacing: AppSpacing.s12,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) {
              if (!hasQuery && index == 0) {
                return AddStoryCard(
                  userPhotoUrl: userPhotoUrl,
                  onTap: _handleAddStory,
                );
              }
              final group = storyGroups[hasQuery ? index : index - 1];
              return StoryGridCard(
                key: ValueKey('story-${group.authorUid}'),
                group: group,
                onTap: () => _openStoryViewer(group),
                onMoreTap: () => _showStoryOptionsSheet(group, allFriends),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'All Friends (${filteredFriends.length})',
                  style: AppTextStyles.settingsTitle.copyWith(
                    color: palette.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _buildAddFriendsLink(palette),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        if (filteredFriends.isEmpty) ...[
          FriendsStatusView(
            icon: hasQuery
                ? Icons.search_off_rounded
                : Icons.people_outline_rounded,
            title: hasQuery ? 'No matching friends' : 'No friends added yet',
            subtitle: hasQuery
                ? 'Try searching by a different name or username.'
                : 'Search for people, accept a request, or scan a Convo QR code to connect.',
            actionLabel: hasQuery ? 'Search all users' : 'Add friends',
            onAction: () => _openFindFriends(context),
          ),
          if (!hasQuery && widget.onQrTap != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Center(
              child: TextButton.icon(
                onPressed: widget.onQrTap,
                icon: Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 18,
                  color: palette.textSecondary,
                ),
                label: Text(
                  'Scan QR code instead',
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _buildFriendsCard(
              palette: palette,
              friends: filteredFriends,
            ),
          ),
      ],
    );
  }

  Widget _buildOnlineTabContent({
    required ConvoPalette palette,
    required List<OnlineFriendItem> onlineItems,
  }) {
    final hasQuery = _query.trim().isNotEmpty;
    if (onlineItems.isEmpty) {
      return FriendsStatusView(
        icon: hasQuery ? Icons.search_off_rounded : Icons.circle_outlined,
        title: hasQuery ? 'No online matches' : 'No friends online right now',
        subtitle: hasQuery
            ? 'No active friends match "$_query".'
            : 'Friends with Active Status turned on will appear here.',
        actionLabel: hasQuery ? 'Search all users' : null,
        onAction: hasQuery ? () => _openFindFriends(context) : null,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: _buildFriendsCard(
        palette: palette,
        friends: onlineItems.map((i) => i.entry).toList(),
      ),
    );
  }

  Widget _buildRequestsTabContent({
    required ConvoPalette palette,
    required List<FriendRequest> incoming,
    required List<FriendRequest> outgoing,
  }) {
    final hasQuery = _query.trim().isNotEmpty;
    if (incoming.isEmpty && outgoing.isEmpty) {
      return FriendsStatusView(
        icon: hasQuery
            ? Icons.search_off_rounded
            : Icons.person_add_alt_1_outlined,
        title: hasQuery ? 'No matching requests' : 'No pending requests',
        subtitle: hasQuery
            ? 'No friend requests match "$_query".'
            : 'New incoming and sent friend requests will appear here.',
        actionLabel: hasQuery ? 'Search all users' : 'Add friends',
        onAction: () => _openFindFriends(context),
      );
    }

    final radius = BorderRadius.circular(AppSpacing.cardRadius);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (incoming.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Incoming (${incoming.length})',
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _buildAddFriendsLink(palette),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Container(
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: radius,
                border: Border.all(color: palette.cardBorder),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < incoming.length; i++) ...[
                    FriendRequestRow(
                      key: ValueKey(incoming[i].id),
                      request: incoming[i],
                      isBusy: _busyRequestIds.contains(incoming[i].id),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 12,
                      ),
                      onAccept: () => _handleAcceptRequest(incoming[i]),
                      onDecline: () => _handleDeclineRequest(incoming[i]),
                    ),
                    if (i < incoming.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: AppSpacing.md + 46 + AppSpacing.s12,
                        endIndent: AppSpacing.md,
                        color: palette.cardDivider,
                      ),
                  ],
                ],
              ),
            ),
          ],
          if (incoming.isNotEmpty && outgoing.isNotEmpty)
            const SizedBox(height: AppSpacing.lg),
          if (outgoing.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Sent (${outgoing.length})',
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: palette.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (incoming.isEmpty) _buildAddFriendsLink(palette),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Container(
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: radius,
                border: Border.all(color: palette.cardBorder),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < outgoing.length; i++) ...[
                    OutgoingFriendRequestRow(
                      key: ValueKey(outgoing[i].id),
                      request: outgoing[i],
                      isBusy: _busyRequestIds.contains(outgoing[i].id),
                      onCancel: () => _handleCancelOutgoing(outgoing[i]),
                    ),
                    if (i < outgoing.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: AppSpacing.md + 44 + AppSpacing.s12,
                        endIndent: AppSpacing.md,
                        color: palette.cardDivider,
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: StreamBuilder<UserProfile?>(
              stream: _myProfileStream,
              builder: (context, myProfileSnap) {
                final myPhoto = myProfileSnap.data?.hasPhoto == true
                    ? myProfileSnap.data!.photoUrl
                    : FirebaseAuth.instance.currentUser?.photoURL;

                return StreamBuilder<Set<String>>(
                  stream: _blockedUidsStream,
                  initialData: const <String>{},
                  builder: (context, blockedSnap) {
                    final blockedUids = blockedSnap.data ?? const <String>{};

                    return StreamBuilder<List<FriendEntry>>(
                      stream: _friendsStream,
                      builder: (context, friendsSnap) {
                        final isLoadingFriends =
                            friendsSnap.connectionState ==
                                ConnectionState.waiting &&
                            !friendsSnap.hasData;
                        final visibleFriends =
                            (friendsSnap.data ?? const <FriendEntry>[])
                                .where((f) => !blockedUids.contains(f.uid))
                                .toList();
                        final friendUidSet = visibleFriends
                            .map((f) => f.uid)
                            .toSet();

                        final allOnlineItems = <OnlineFriendItem>[];
                        for (final f in visibleFriends) {
                          final presence = _presenceMap[f.uid];
                          if (presence != null && presence.isVisibleOnline) {
                            allOnlineItems.add(
                              OnlineFriendItem(entry: f, presence: presence),
                            );
                          }
                        }

                        final filteredFriends = visibleFriends
                            .where(_matchesFriend)
                            .toList();
                        final filteredOnlineItems = allOnlineItems
                            .where((item) => _matchesFriend(item.entry))
                            .toList();

                        return StreamBuilder<List<FriendRequest>>(
                          stream: _incomingRequestsStream,
                          initialData: const <FriendRequest>[],
                          builder: (context, incomingSnap) {
                            final allIncoming =
                                (incomingSnap.data ?? const <FriendRequest>[])
                                    .where(
                                      (r) => !blockedUids.contains(r.fromUid),
                                    )
                                    .toList();
                            final filteredIncoming = allIncoming
                                .where(
                                  (r) =>
                                      _matchesQuery(r.fromUser.displayName) ||
                                      _matchesQuery(r.fromUser.username),
                                )
                                .toList();

                            return StreamBuilder<List<FriendRequest>>(
                              stream: _outgoingRequestsStream,
                              initialData: const <FriendRequest>[],
                              builder: (context, outgoingSnap) {
                                final filteredOutgoing =
                                    (outgoingSnap.data ??
                                            const <FriendRequest>[])
                                        .where(
                                          (r) =>
                                              !blockedUids.contains(r.toUid) &&
                                              (_matchesQuery(
                                                    r.toUser.displayName,
                                                  ) ||
                                                  _matchesQuery(
                                                    r.toUser.username,
                                                  )),
                                        )
                                        .toList();

                                return StreamBuilder<Set<String>>(
                                  stream: _mutedStoryUidsStream,
                                  initialData: const <String>{},
                                  builder: (context, mutedSnap) {
                                    final mutedStoryUids =
                                        mutedSnap.data ?? const <String>{};

                                    return StreamBuilder<List<StoryItem>>(
                                      stream: _storiesStream,
                                      initialData: const <StoryItem>[],
                                      builder: (context, storiesSnap) {
                                        final storyGroups = _groupStories(
                                          allStories:
                                              storiesSnap.data ??
                                              const <StoryItem>[],
                                          friendUids: friendUidSet,
                                          blockedUids: blockedUids,
                                          mutedStoryUids: mutedStoryUids,
                                        );

                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            FriendsHeader(
                                              userPhotoUrl: myPhoto,
                                              onProfileTap: widget.onProfileTap,
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    AppSpacing.lg,
                                                    AppSpacing.xs,
                                                    AppSpacing.lg,
                                                    AppSpacing.s12,
                                                  ),
                                              child: AppSearchBar(
                                                controller: _searchController,
                                                hintText: 'Search people',
                                                trailingIcon: _query.isNotEmpty
                                                    ? Icons.close_rounded
                                                    : Icons
                                                          .qr_code_scanner_rounded,
                                                trailingTooltip:
                                                    _query.isNotEmpty
                                                    ? 'Clear search'
                                                    : 'Scan QR code',
                                                onChanged: (value) => setState(
                                                  () => _query = value,
                                                ),
                                                onTrailingTap: _query.isNotEmpty
                                                    ? () {
                                                        _searchController
                                                            .clear();
                                                        setState(
                                                          () => _query = '',
                                                        );
                                                      }
                                                    : widget.onQrTap,
                                              ),
                                            ),
                                            SingleChildScrollView(
                                              scrollDirection: Axis.horizontal,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: AppSpacing.lg,
                                                  ),
                                              child: Row(
                                                children: [
                                                  AppFilterChip(
                                                    label:
                                                        'All (${visibleFriends.length})',
                                                    isSelected:
                                                        _activeTab ==
                                                        _FriendsFilterTab.all,
                                                    onTap: () => setState(
                                                      () => _activeTab =
                                                          _FriendsFilterTab.all,
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.sm,
                                                  ),
                                                  AppFilterChip(
                                                    label:
                                                        'Online (${allOnlineItems.length})',
                                                    isSelected:
                                                        _activeTab ==
                                                        _FriendsFilterTab
                                                            .online,
                                                    onTap: () => setState(
                                                      () => _activeTab =
                                                          _FriendsFilterTab
                                                              .online,
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    width: AppSpacing.sm,
                                                  ),
                                                  AppFilterChip(
                                                    label:
                                                        'Requests (${allIncoming.length})',
                                                    isSelected:
                                                        _activeTab ==
                                                        _FriendsFilterTab
                                                            .requests,
                                                    onTap: () => setState(
                                                      () => _activeTab =
                                                          _FriendsFilterTab
                                                              .requests,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.md,
                                            ),
                                            Expanded(
                                              child: isLoadingFriends
                                                  ? Center(
                                                      child:
                                                          CircularProgressIndicator(
                                                            color:
                                                                palette.primary,
                                                          ),
                                                    )
                                                  : SingleChildScrollView(
                                                      keyboardDismissBehavior:
                                                          ScrollViewKeyboardDismissBehavior
                                                              .onDrag,
                                                      padding: EdgeInsets.only(
                                                        bottom: widget
                                                            .bottomNavigationClearance,
                                                      ),
                                                      child: switch (_activeTab) {
                                                        _FriendsFilterTab.all =>
                                                          _buildAllTabContent(
                                                            palette: palette,
                                                            userPhotoUrl:
                                                                myPhoto,
                                                            allFriends:
                                                                visibleFriends,
                                                            filteredFriends:
                                                                filteredFriends,
                                                            onlineItems:
                                                                filteredOnlineItems,
                                                            incomingRequests:
                                                                filteredIncoming,
                                                            storyGroups:
                                                                storyGroups,
                                                            mutedStoryCount:
                                                                mutedStoryUids
                                                                    .length,
                                                          ),
                                                        _FriendsFilterTab
                                                            .online =>
                                                          _buildOnlineTabContent(
                                                            palette: palette,
                                                            onlineItems:
                                                                filteredOnlineItems,
                                                          ),
                                                        _FriendsFilterTab
                                                            .requests =>
                                                          _buildRequestsTabContent(
                                                            palette: palette,
                                                            incoming:
                                                                filteredIncoming,
                                                            outgoing:
                                                                filteredOutgoing,
                                                          ),
                                                      },
                                                    ),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
