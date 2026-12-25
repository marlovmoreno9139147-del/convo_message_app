import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/presence_utils.dart';

enum FriendRelationship { none, outgoingPending, incomingPending, friends }

class FriendEntry {
  const FriendEntry({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.photoUrl,
    this.createdAt,
  });

  final String uid;
  final String displayName;
  final String username;
  final String photoUrl;
  final DateTime? createdAt;

  bool get hasPhoto => photoUrl.trim().isNotEmpty;
  String get handle => username.trim().isNotEmpty ? '@${username.trim()}' : '';

  factory FriendEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final created = data['createdAt'];

    return FriendEntry(
      uid: (data['uid'] as String?)?.trim().isNotEmpty == true
          ? (data['uid'] as String).trim()
          : doc.id,
      displayName: (data['displayName'] as String?)?.trim() ?? 'Convo User',
      username: (data['username'] as String?)?.trim() ?? '',
      photoUrl: (data['photoUrl'] as String?)?.trim() ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

/// Lightweight live snapshot of a friend's `users/{uid}` document used for
/// accurate online counts and display details without opening N individual
/// profile listeners.
class FriendPresence {
  const FriendPresence({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.photoUrl,
    required this.isOnline,
    required this.showOnlineStatus,
    this.lastSeen,
  });

  final String uid;
  final String displayName;
  final String username;
  final String photoUrl;
  final bool isOnline;
  final bool showOnlineStatus;
  final DateTime? lastSeen;

  bool get hasPhoto => photoUrl.trim().isNotEmpty;
  bool get isVisibleOnline => isUserEffectivelyOnline(
    isOnline: isOnline,
    showOnlineStatus: showOnlineStatus,
    lastSeen: lastSeen,
  );
  String get handle => username.trim().isNotEmpty ? '@${username.trim()}' : '';

  factory FriendPresence.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final privacy = data['privacy'];
    final showOnline = privacy is Map
        ? (privacy['showOnlineStatus'] as bool? ?? true)
        : true;
    final lastSeenRaw = data['lastSeen'];

    return FriendPresence(
      uid: (data['uid'] as String?)?.trim().isNotEmpty == true
          ? (data['uid'] as String).trim()
          : doc.id,
      displayName: (data['displayName'] as String?)?.trim() ?? 'Convo User',
      username: (data['username'] as String?)?.trim() ?? '',
      photoUrl: (data['photoUrl'] as String?)?.trim() ?? '',
      isOnline: data['isOnline'] as bool? ?? false,
      showOnlineStatus: showOnline,
      lastSeen: lastSeenRaw is Timestamp ? lastSeenRaw.toDate() : null,
    );
  }
}
