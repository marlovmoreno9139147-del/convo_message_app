import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../friends/models/story_item.dart';
import '../../friends/screens/story_viewer_screen.dart';
import '../../friends/services/friends_service.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../models/notification_filter.dart';
import '../models/notification_group.dart';
import '../models/notification_item.dart';
import '../services/notifications_service.dart';
import '../widgets/organisms/notification_section.dart';
import '../widgets/organisms/notifications_empty_state.dart';
import '../widgets/organisms/notifications_header.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.onProfileTap,
    this.bottomNavigationClearance = 112,
  });

  final VoidCallback onProfileTap;
  final double bottomNavigationClearance;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationsService _notificationsService = NotificationsService();
  final ProfileService _profileService = ProfileService();
  final FriendsService _friendsService = FriendsService();

  User? _currentUser;
  Stream<UserProfile?>? _profileStream;
  Stream<List<AppNotification>>? _notificationsStream;

  NotificationFilter _selectedFilter = NotificationFilter.all;
  Set<String> _readIds = <String>{};
  Set<String> _dismissedIds = <String>{};
  final Set<String> _busyAcceptIds = <String>{};
  final Set<String> _busyDeclineIds = <String>{};

  @override
  void initState() {
    super.initState();
    _initUserStreams();
  }

  void _initUserStreams() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _currentUser = null;
      _profileStream = null;
      _notificationsStream = null;
      return;
    }

    if (_currentUser?.uid != user.uid || _notificationsStream == null) {
      _currentUser = user;
      _profileStream = _profileService.streamProfile(user.uid);
      _notificationsStream = _notificationsService.streamNotifications();
      _loadLocalState(user.uid);
    }
  }

  Future<void> _loadLocalState(String uid) async {
    final readIds = await _notificationsService.loadReadIds(uid);
    final dismissedIds = await _notificationsService.loadDismissedIds(uid);
    if (!mounted || _currentUser?.uid != uid) return;
    setState(() {
      _readIds = readIds;
      _dismissedIds = dismissedIds;
    });
  }

  List<AppNotification> _applyLocalState(List<AppNotification> raw) {
    return raw
        .where((item) => !_dismissedIds.contains(item.id))
        .map(
          (item) => _readIds.contains(item.id)
              ? item.copyWith(isRead: true)
              : item,
        )
        .toList();
  }

  List<AppNotification> _filterItems(List<AppNotification> items) {
    return switch (_selectedFilter) {
      NotificationFilter.all => items,
      NotificationFilter.unread => items.where((i) => !i.isRead).toList(),
      NotificationFilter.requests => items.where((i) => i.isRequest).toList(),
    };
  }

  Future<void> _markAsRead(AppNotification item) async {
    final uid = _currentUser?.uid;
    if (uid == null || item.isRead) return;

    setState(() => _readIds = {..._readIds, item.id});
    await _notificationsService.saveReadIds(uid, _readIds);
    if (item.source == NotificationSource.firestore) {
      await _notificationsService.markFirestoreNotificationRead(item.id);
    }
  }

  Future<void> _markAllAsRead(List<AppNotification> items) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    final unread = items.where((item) => !item.isRead).toList();
    if (unread.isEmpty) return;

    final updated = {..._readIds, for (final item in unread) item.id};
    setState(() => _readIds = updated);
    await _notificationsService.saveReadIds(uid, updated);

    final firestoreIds = unread
        .where((item) => item.source == NotificationSource.firestore)
        .map((item) => item.id);
    await _notificationsService.markAllFirestoreNotificationsRead(firestoreIds);

    if (!mounted) return;
    AppSnackBar.showSuccess(context, 'All notifications marked as read.');
  }

  Future<void> _dismissNotification(AppNotification item) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    final updated = {..._dismissedIds, item.id};
    setState(() => _dismissedIds = updated);
    await _notificationsService.saveDismissedIds(uid, updated);
  }

  Future<void> _handleNotificationTap(AppNotification item) async {
    await _markAsRead(item);
    if (!mounted) return;

    // 1. Story post or reaction -> open StoryViewerScreen when available
    if (item.storyItem != null) {
      final story = item.storyItem!;
      final isMine = story.authorUid == _currentUser?.uid;
      final group = StoryGroup(
        authorUid: story.authorUid,
        authorName: story.authorName,
        authorPhotoUrl: story.authorPhotoUrl,
        stories: [story],
        isMine: isMine,
        hasUnseen: !story.isViewedBy(_currentUser?.uid ?? ''),
      );
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StoryViewerScreen(
            group: group,
            friendsService: _friendsService,
          ),
        ),
      );
      return;
    }

    // 2. Chat / mention / message request -> open ChatRoomScreen when peer exists
    final peerUid =
        item.actorUid ??
        item.chatThread?.otherParticipantUid(_currentUser?.uid ?? '');
    if (peerUid != null &&
        peerUid.isNotEmpty &&
        (item.chatId != null || item.chatThread != null)) {
      final peer = await _notificationsService.fetchUserProfile(peerUid);
      if (!mounted) return;
      if (peer != null) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ChatRoomScreen(peer: peer, initialChatId: item.chatId),
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    if (item.type == NotificationType.securityAlert) {
      AppSnackBar.showSuccess(
        context,
        'Review your active sessions in Profile > Password & Security.',
      );
    }
  }

  Future<void> _handleAcceptRequest(AppNotification item) async {
    if (_busyAcceptIds.contains(item.id) || _busyDeclineIds.contains(item.id)) {
      return;
    }
    setState(() => _busyAcceptIds.add(item.id));
    try {
      if (item.friendRequest != null) {
        await _notificationsService.acceptFriendRequest(item.friendRequest!);
        if (!mounted) return;
        AppSnackBar.showSuccess(
          context,
          'You and ${item.actorName} are now friends!',
        );
      } else if (item.chatThread != null) {
        await _notificationsService.acceptMessageRequest(
          item.chatThread!.chatId,
        );
        if (!mounted) return;
        AppSnackBar.showSuccess(
          context,
          'Message request from ${item.actorName} accepted.',
        );
      }
      await _markAsRead(item);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not accept request. Try again.');
    } finally {
      if (mounted) setState(() => _busyAcceptIds.remove(item.id));
    }
  }

  Future<void> _handleDeclineRequest(AppNotification item) async {
    if (_busyAcceptIds.contains(item.id) || _busyDeclineIds.contains(item.id)) {
      return;
    }
    setState(() => _busyDeclineIds.add(item.id));
    try {
      if (item.friendRequest != null) {
        await _notificationsService.declineFriendRequest(item.friendRequest!);
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Friend request declined.');
      } else if (item.chatThread != null) {
        await _notificationsService.declineMessageRequest(
          item.chatThread!.chatId,
        );
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Message request declined.');
      }
      await _dismissNotification(item);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not decline request. Try again.');
    } finally {
      if (mounted) setState(() => _busyDeclineIds.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    _initUserStreams();
    final palette = context.palette;

    return StreamBuilder<UserProfile?>(
      stream: _profileStream,
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data;
        final photoUrl = profile != null
            ? (profile.hasPhoto ? profile.photoUrl : null)
            : _currentUser?.photoURL;

        return StreamBuilder<List<AppNotification>>(
          stream: _notificationsStream,
          builder: (context, snapshot) {
            final rawItems = snapshot.data ?? const <AppNotification>[];
            final allItems = _applyLocalState(rawItems);
            final unreadCount = allItems.where((i) => !i.isRead).length;
            final requestsCount = allItems.where((i) => i.isRequest).length;
            final filteredItems = _filterItems(allItems);
            final groups = NotificationGroup.groupByDate(filteredItems);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NotificationsHeader(
                  profilePhotoUrl: photoUrl,
                  onProfileTap: widget.onProfileTap,
                  selectedFilter: _selectedFilter,
                  allCount: allItems.length,
                  unreadCount: unreadCount,
                  requestsCount: requestsCount,
                  onFilterSelected: (filter) {
                    setState(() => _selectedFilter = filter);
                  },
                  onMarkAllRead: () => _markAllAsRead(allItems),
                ),
                const SizedBox(height: AppSpacing.xs),
                Expanded(
                  child:
                      snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 100),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: palette.primary,
                            ),
                          ),
                        )
                      : groups.isEmpty
                      ? NotificationsEmptyState(filter: _selectedFilter)
                      : ListView.builder(
                          padding: EdgeInsets.only(
                            bottom: widget.bottomNavigationClearance,
                          ),
                          itemCount: groups.length,
                          itemBuilder: (context, index) {
                            return NotificationSection(
                              group: groups[index],
                              profileService: _profileService,
                              onNotificationTap: _handleNotificationTap,
                              onNotificationDismiss: _dismissNotification,
                              onAcceptRequest: _handleAcceptRequest,
                              onDeclineRequest: _handleDeclineRequest,
                              busyAcceptIds: _busyAcceptIds,
                              busyDeclineIds: _busyDeclineIds,
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
