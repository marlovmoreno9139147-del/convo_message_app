import 'package:cloud_firestore/cloud_firestore.dart';

import 'chat_thread.dart';

class ChatPreference {
  const ChatPreference({
    this.isPinned = false,
    this.isMuted = false,
    this.isMarkedUnread = false,
    this.hiddenAt,
  });

  static const ChatPreference empty = ChatPreference();

  final bool isPinned;
  final bool isMuted;
  final bool isMarkedUnread;
  final DateTime? hiddenAt;

  /// Returns `true` when the user deleted this chat and no newer message has
  /// arrived since then.
  bool isHiddenFor(ChatThread thread) {
    final hidden = hiddenAt;
    if (hidden == null) return false;
    final activity = thread.lastMessageAt ?? thread.updatedAt;
    if (activity == null) return false;
    return !activity.isAfter(hidden);
  }

  /// Returns `false` for messages sent on or before [hiddenAt] so reopening a
  /// deleted chat starts fresh for this user. Pending outgoing messages
  /// (`createdAt == null`) always stay visible.
  bool isMessageVisible(DateTime? messageCreatedAt) {
    final hidden = hiddenAt;
    if (hidden == null) return true;
    if (messageCreatedAt == null) return true;
    return messageCreatedAt.isAfter(hidden);
  }

  factory ChatPreference.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawHiddenAt = data['hiddenAt'];

    return ChatPreference(
      isPinned: (data['isPinned'] as bool?) ?? false,
      isMuted: (data['isMuted'] as bool?) ?? false,
      isMarkedUnread: (data['isMarkedUnread'] as bool?) ?? false,
      hiddenAt: rawHiddenAt is Timestamp ? rawHiddenAt.toDate() : null,
    );
  }
}
