import 'package:cloud_firestore/cloud_firestore.dart';

enum FriendRequestStatus {
  pending,
  accepted,
  declined;

  static FriendRequestStatus fromValue(String? value) {
    return switch (value) {
      'accepted' => FriendRequestStatus.accepted,
      'declined' => FriendRequestStatus.declined,
      _ => FriendRequestStatus.pending,
    };
  }
}

class FriendRequestUserSnapshot {
  const FriendRequestUserSnapshot({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.photoUrl,
  });

  final String uid;
  final String displayName;
  final String username;
  final String photoUrl;

  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  factory FriendRequestUserSnapshot.fromMap(
    String fallbackUid,
    Map<String, dynamic>? map,
  ) {
    final data = map ?? const <String, dynamic>{};
    return FriendRequestUserSnapshot(
      uid: fallbackUid,
      displayName: (data['displayName'] as String?)?.trim().isNotEmpty == true
          ? (data['displayName'] as String).trim()
          : 'Convo User',
      username: (data['username'] as String?)?.trim() ?? '',
      photoUrl: (data['photoUrl'] as String?)?.trim() ?? '',
    );
  }
}

class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.status,
    required this.fromUser,
    required this.toUser,
    this.createdAt,
    this.respondedAt,
  });

  final String id;
  final String fromUid;
  final String toUid;
  final FriendRequestStatus status;
  final FriendRequestUserSnapshot fromUser;
  final FriendRequestUserSnapshot toUser;
  final DateTime? createdAt;
  final DateTime? respondedAt;

  bool get isPending => status == FriendRequestStatus.pending;

  factory FriendRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final fromUid = (data['fromUid'] as String?)?.trim() ?? '';
    final toUid = (data['toUid'] as String?)?.trim() ?? '';
    final created = data['createdAt'];
    final responded = data['respondedAt'];

    return FriendRequest(
      id: doc.id,
      fromUid: fromUid,
      toUid: toUid,
      status: FriendRequestStatus.fromValue(data['status'] as String?),
      fromUser: FriendRequestUserSnapshot.fromMap(
        fromUid,
        data['fromInfo'] is Map<String, dynamic>
            ? data['fromInfo'] as Map<String, dynamic>
            : null,
      ),
      toUser: FriendRequestUserSnapshot.fromMap(
        toUid,
        data['toInfo'] is Map<String, dynamic>
            ? data['toInfo'] as Map<String, dynamic>
            : null,
      ),
      createdAt: created is Timestamp ? created.toDate() : null,
      respondedAt: responded is Timestamp ? responded.toDate() : null,
    );
  }
}
