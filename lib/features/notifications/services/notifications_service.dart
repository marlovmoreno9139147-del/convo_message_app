import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../chat/models/chat_thread.dart';
import '../../chat/services/chat_service.dart';
import '../../friends/models/friend_request.dart';
import '../../friends/models/story_item.dart';
import '../../friends/services/friends_service.dart';
import '../../profile/models/user_profile.dart';
import '../models/notification_item.dart';

class NotificationsService {
  NotificationsService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FriendsService? friendsService,
    ChatService? chatService,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _friendsService = friendsService ?? FriendsService(),
       _chatService = chatService ?? ChatService();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FriendsService _friendsService;
  final ChatService _chatService;

  static const String _readIdsPrefix = 'convo_read_notifications_';
  static const String _dismissedIdsPrefix = 'convo_dismissed_notifications_';

  String? get currentUid => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _notificationsRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('notifications');

  Future<Set<String>> loadReadIds(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList('$_readIdsPrefix$uid') ?? const <String>[])
        .toSet();
  }

  Future<void> saveReadIds(String uid, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = ids.length > 300 ? ids.toList().sublist(ids.length - 300) : ids.toList();
    await prefs.setStringList('$_readIdsPrefix$uid', trimmed);
  }

  Future<Set<String>> loadDismissedIds(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList('$_dismissedIdsPrefix$uid') ?? const <String>[])
        .toSet();
  }

  Future<void> saveDismissedIds(String uid, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = ids.length > 300 ? ids.toList().sublist(ids.length - 300) : ids.toList();
    await prefs.setStringList('$_dismissedIdsPrefix$uid', trimmed);
  }

  /// Persists read state to Firestore when the notification originates from
  /// `users/{uid}/notifications`.
  Future<void> markFirestoreNotificationRead(String notificationId) async {
    final uid = currentUid;
    if (uid == null) return;
    try {
      await _notificationsRef(uid).doc(notificationId).update({'isRead': true});
    } catch (_) {
      // Safe fallback when doc is already deleted or read-only.
    }
  }

  /// Marks all persisted Firestore notifications as read in a batch.
  Future<void> markAllFirestoreNotificationsRead(
    Iterable<String> notificationIds,
  ) async {
    final uid = currentUid;
    if (uid == null || notificationIds.isEmpty) return;
    try {
      final batch = _firestore.batch();
      for (final id in notificationIds) {
        batch.update(_notificationsRef(uid).doc(id), {'isRead': true});
      }
      await batch.commit();
    } catch (_) {
      // Safe fallback.
    }
  }

  /// Streams a unified feed combining:
  /// - `users/{uid}/notifications` (mentions, reactions, invites, alerts, birthdays)
  /// - Live incoming friend requests
  /// - Live active stories posted by friends
  /// - Live reactions on the user's own active stories
  /// - Live incoming message requests & unread chat reminders
  Stream<List<AppNotification>> streamNotifications() {
    final uid = currentUid;
    if (uid == null) return Stream.value(const <AppNotification>[]);

    late final StreamController<List<AppNotification>> controller;
    final subs = <StreamSubscription<dynamic>>[];

    List<AppNotification> customItems = const <AppNotification>[];
    List<FriendRequest> incomingRequests = const <FriendRequest>[];
    List<StoryItem> activeStories = const <StoryItem>[];
    List<ChatThread> chats = const <ChatThread>[];

    void emit() {
      if (controller.isClosed) return;
      final merged = _buildFeed(
        currentUid: uid,
        customItems: customItems,
        incomingRequests: incomingRequests,
        activeStories: activeStories,
        chats: chats,
      );
      controller.add(merged);
    }

    controller = StreamController<List<AppNotification>>.broadcast(
      onListen: () {
        subs.add(
          _notificationsRef(uid)
              .orderBy('createdAt', descending: true)
              .limit(60)
              .snapshots()
              .listen(
                (snap) {
                  customItems = snap.docs
                      .map(AppNotification.fromFirestoreDoc)
                      .toList();
                  emit();
                },
                onError: (_) {
                  // Keep other live sources working if collection/index fails.
                  emit();
                },
              ),
        );

        subs.add(
          _friendsService.streamIncomingRequests().listen(
            (items) {
              incomingRequests = items;
              emit();
            },
            onError: (_) => emit(),
          ),
        );

        subs.add(
          _friendsService.streamActiveStories().listen(
            (items) {
              activeStories = items;
              emit();
            },
            onError: (_) => emit(),
          ),
        );

        subs.add(
          _chatService.streamUserChats().listen(
            (items) {
              chats = items;
              emit();
            },
            onError: (_) => emit(),
          ),
        );

        // Emit initial empty list quickly so UI doesn't stall if a stream is slow.
        scheduleMicrotask(emit);
      },
      onCancel: () {
        for (final sub in subs) {
          sub.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }

  List<AppNotification> _buildFeed({
    required String currentUid,
    required List<AppNotification> customItems,
    required List<FriendRequest> incomingRequests,
    required List<StoryItem> activeStories,
    required List<ChatThread> chats,
  }) {
    final result = <AppNotification>[...customItems];

    // 1. Incoming Friend Requests -> Add Friend reminders
    for (final req in incomingRequests) {
      if (!req.isPending) continue;
      final sender = req.fromUser;
      result.add(
        AppNotification(
          id: 'fr_${req.id}',
          type: NotificationType.friendRequest,
          actorUid: sender.uid,
          actorName: sender.displayName,
          actorPhotoUrl: sender.photoUrl,
          actionText: 'sent you a friend request.',
          previewText: sender.username.trim().isNotEmpty
              ? '@${sender.username.trim()} wants to connect on Convo'
              : 'Tap Accept to start chatting and see their stories',
          createdAt: req.createdAt ?? DateTime.now(),
          source: NotificationSource.friendRequest,
          friendRequest: req,
        ),
      );
    }

    // 2. Friend's Story posts & Reactions on my own stories
    for (final story in activeStories) {
      if (story.isExpired()) continue;

      if (story.authorUid != currentUid) {
        result.add(
          AppNotification(
            id: 'story_${story.id}',
            type: NotificationType.storyPost,
            actorUid: story.authorUid,
            actorName: story.authorName,
            actorPhotoUrl: story.authorPhotoUrl,
            actionText: 'posted a new',
            targetName: 'Story',
            previewText: story.caption.isNotEmpty
                ? '"${story.caption}"'
                : 'Tap to view before it expires in 24h',
            createdAt: story.createdAt ?? DateTime.now(),
            isRead: story.isViewedBy(currentUid),
            source: NotificationSource.storyPost,
            storyId: story.id,
            storyItem: story,
          ),
        );
      } else {
        // Reactions left by friends on the current user's story
        story.reactions.forEach((reactorUid, reactionType) {
          if (reactorUid == currentUid) return;
          final reactedAt =
              story.viewedAtBy[reactorUid] ?? story.createdAt ?? DateTime.now();
          result.add(
            AppNotification(
              id: 'story_react_${story.id}_$reactorUid',
              type: NotificationType.reaction,
              actorUid: reactorUid,
              actorName: 'A friend',
              actionText: 'reacted ${reactionType.emoji} to your',
              targetName: 'Story',
              previewText: story.caption.isNotEmpty ? '"${story.caption}"' : null,
              reactionEmoji: reactionType.emoji,
              createdAt: reactedAt,
              source: NotificationSource.storyReaction,
              storyId: story.id,
              storyItem: story,
            ),
          );
        });
      }
    }

    // 3. Incoming Message Requests & Unread Chat Reminders
    for (final thread in chats) {
      final peerUid = thread.otherParticipantUid(currentUid);
      final peerInfo = thread.peerInfo(currentUid);
      final displayName = peerInfo?.displayName.trim().isNotEmpty == true
          ? peerInfo!.displayName.trim()
          : 'Convo User';
      final photoUrl = peerInfo?.hasPhoto == true ? peerInfo!.photoUrl : null;
      final timestamp =
          thread.lastMessageAt ?? thread.updatedAt ?? DateTime.now();

      if (thread.isIncomingRequest(currentUid)) {
        result.add(
          AppNotification(
            id: 'msg_req_${thread.chatId}',
            type: NotificationType.messageRequest,
            actorUid: peerUid,
            actorName: displayName,
            actorPhotoUrl: photoUrl,
            actionText: 'sent you a',
            targetName: 'Message Request',
            previewText: thread.lastMessageText.isNotEmpty
                ? '"${thread.lastMessageText}"'
                : 'Tap to preview and reply',
            createdAt: timestamp,
            source: NotificationSource.messageRequest,
            chatId: thread.chatId,
            chatThread: thread,
          ),
        );
      } else {
        final unreadCount = thread.unreadCountFor(currentUid);
        if (unreadCount > 0) {
          final isMention = thread.lastMessageText.contains('@');
          final senderUid = thread.isGroup &&
                  thread.lastMessageSenderId.trim().isNotEmpty
              ? thread.lastMessageSenderId.trim()
              : peerUid;
          final senderInfo = thread.isGroup
              ? thread.participantInfo[senderUid]
              : peerInfo;
          final actorDisplayName =
              senderInfo?.displayName.trim().isNotEmpty == true
              ? senderInfo!.displayName.trim()
              : displayName;
          final actorPhoto = senderInfo?.hasPhoto == true
              ? senderInfo!.photoUrl
              : photoUrl;
          final groupLabel = thread.groupName.trim().isNotEmpty
              ? thread.groupName.trim()
              : 'Group Chat';

          result.add(
            AppNotification(
              id: 'chat_unread_${thread.chatId}_$unreadCount',
              type: isMention
                  ? NotificationType.mention
                  : NotificationType.unreadReminder,
              actorUid: senderUid,
              actorName: actorDisplayName,
              actorPhotoUrl: actorPhoto,
              actionText: isMention
                  ? 'mentioned you in'
                  : 'sent you $unreadCount unread ${unreadCount == 1 ? 'message' : 'messages'} in',
              targetName: thread.isGroup ? groupLabel : 'Direct Chat',
              previewText: thread.lastMessageText.isNotEmpty
                  ? '"${thread.lastMessageText}"'
                  : null,
              createdAt: timestamp,
              source: NotificationSource.unreadChat,
              chatId: thread.chatId,
              chatThread: thread,
            ),
          );
        }
      }
    }

    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<void> acceptFriendRequest(FriendRequest request) =>
      _friendsService.acceptFriendRequest(request);

  Future<void> declineFriendRequest(FriendRequest request) =>
      _friendsService.declineFriendRequest(request);

  Future<void> acceptMessageRequest(String chatId) =>
      _chatService.acceptMessageRequest(chatId);

  Future<void> declineMessageRequest(String chatId) =>
      _chatService.declineMessageRequest(chatId);

  Future<UserProfile?> fetchUserProfile(String uid) =>
      _chatService.fetchUserProfile(uid);
}
