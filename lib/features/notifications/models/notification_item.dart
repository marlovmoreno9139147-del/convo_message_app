import 'package:cloud_firestore/cloud_firestore.dart';

import '../../chat/models/chat_thread.dart';
import '../../friends/models/friend_request.dart';
import '../../friends/models/story_item.dart';

enum NotificationType {
  mention,
  storyPost,
  reaction,
  friendRequest,
  friendAccepted,
  messageRequest,
  groupInvite,
  unreadReminder,
  birthdayReminder,
  securityAlert;

  bool get isRequest =>
      this == NotificationType.friendRequest ||
      this == NotificationType.messageRequest ||
      this == NotificationType.groupInvite;

  static NotificationType fromValue(String? raw) {
    return switch (raw?.trim()) {
      'mention' => NotificationType.mention,
      'story_post' || 'storyPost' => NotificationType.storyPost,
      'reaction' => NotificationType.reaction,
      'friend_request' || 'friendRequest' => NotificationType.friendRequest,
      'friend_accepted' || 'friendAccepted' => NotificationType.friendAccepted,
      'message_request' || 'messageRequest' => NotificationType.messageRequest,
      'group_invite' || 'groupInvite' => NotificationType.groupInvite,
      'unread_reminder' || 'unreadReminder' => NotificationType.unreadReminder,
      'birthday_reminder' ||
      'birthdayReminder' => NotificationType.birthdayReminder,
      'security_alert' || 'securityAlert' => NotificationType.securityAlert,
      _ => NotificationType.mention,
    };
  }
}

enum NotificationSource {
  firestore,
  friendRequest,
  storyPost,
  storyReaction,
  messageRequest,
  unreadChat,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.actorName,
    required this.actionText,
    required this.createdAt,
    this.actorUid,
    this.actorPhotoUrl,
    this.targetName,
    this.previewText,
    this.reactionEmoji,
    this.isRead = false,
    this.source = NotificationSource.firestore,
    this.chatId,
    this.storyId,
    this.friendRequest,
    this.chatThread,
    this.storyItem,
  });

  final String id;
  final NotificationType type;
  final String actorName;
  final String actionText;
  final DateTime createdAt;

  final String? actorUid;
  final String? actorPhotoUrl;

  /// Bold context name (e.g., group name "Capstone Project 1", "your story").
  final String? targetName;

  /// Optional quoted snippet or preview text shown after the title.
  final String? previewText;

  /// Emoji badge for reaction notifications (e.g., "❤️", "😂").
  final String? reactionEmoji;

  final bool isRead;
  final NotificationSource source;

  final String? chatId;
  final String? storyId;
  final FriendRequest? friendRequest;
  final ChatThread? chatThread;
  final StoryItem? storyItem;

  bool get isRequest => type.isRequest;
  bool get hasActorPhoto =>
      actorPhotoUrl != null && actorPhotoUrl!.trim().isNotEmpty;

  AppNotification copyWith({
    bool? isRead,
    String? actorName,
    String? actorPhotoUrl,
  }) {
    return AppNotification(
      id: id,
      type: type,
      actorName: actorName ?? this.actorName,
      actionText: actionText,
      createdAt: createdAt,
      actorUid: actorUid,
      actorPhotoUrl: actorPhotoUrl ?? this.actorPhotoUrl,
      targetName: targetName,
      previewText: previewText,
      reactionEmoji: reactionEmoji,
      isRead: isRead ?? this.isRead,
      source: source,
      chatId: chatId,
      storyId: storyId,
      friendRequest: friendRequest,
      chatThread: chatThread,
      storyItem: storyItem,
    );
  }

  factory AppNotification.fromFirestoreDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final createdRaw = data['createdAt'];
    final createdAt = createdRaw is Timestamp
        ? createdRaw.toDate()
        : DateTime.now();

    final rawActorName = (data['actorName'] as String?)?.trim() ?? '';
    final rawAction = (data['actionText'] as String?)?.trim() ?? '';
    final rawTarget = (data['targetName'] as String?)?.trim();
    final rawPreview = (data['previewText'] as String?)?.trim();
    final rawEmoji = (data['reactionEmoji'] as String?)?.trim();

    return AppNotification(
      id: doc.id,
      type: NotificationType.fromValue(data['type'] as String?),
      actorName: rawActorName.isNotEmpty ? rawActorName : 'Convo',
      actionText: rawAction.isNotEmpty ? rawAction : 'sent you a notification',
      createdAt: createdAt,
      actorUid: (data['actorUid'] as String?)?.trim(),
      actorPhotoUrl: (data['actorPhotoUrl'] as String?)?.trim(),
      targetName: (rawTarget != null && rawTarget.isNotEmpty)
          ? rawTarget
          : null,
      previewText: (rawPreview != null && rawPreview.isNotEmpty)
          ? rawPreview
          : null,
      reactionEmoji: (rawEmoji != null && rawEmoji.isNotEmpty)
          ? rawEmoji
          : null,
      isRead: data['isRead'] == true,
      source: NotificationSource.firestore,
      chatId: (data['chatId'] as String?)?.trim(),
      storyId: (data['storyId'] as String?)?.trim(),
    );
  }
}
