import 'package:cloud_firestore/cloud_firestore.dart';

class BlockedUser {
  const BlockedUser({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.photoUrl,
    this.blockedAt,
  });

  final String uid;
  final String displayName;
  final String username;
  final String photoUrl;
  final DateTime? blockedAt;

  String get handle => username.isNotEmpty ? '@$username' : '';
  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  factory BlockedUser.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return BlockedUser(
      uid: (data['uid'] as String?) ?? doc.id,
      displayName: (data['displayName'] as String?) ?? 'Convo User',
      username: (data['username'] as String?) ?? '',
      photoUrl: (data['photoUrl'] as String?) ?? '',
      blockedAt: (data['blockedAt'] as Timestamp?)?.toDate(),
    );
  }
}