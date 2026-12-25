import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/utils/presence_utils.dart';
import 'notification_settings.dart';
import 'privacy_settings.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.email,
    required this.photoUrl,
    this.photoPublicId = '',
    required this.bio,
    this.qrToken = '',
    required this.isOnline,
    this.lastSeen,
    this.createdAt,
    this.updatedAt,
    this.privacy = const PrivacySettings(),
    this.notifications = const NotificationSettings(),
  });

  final String uid;
  final String displayName;
  final String username;
  final String email;
  final String photoUrl;
  final String photoPublicId;
  final String bio;
  final String qrToken;
  final bool isOnline;
  final DateTime? lastSeen;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final PrivacySettings privacy;
  final NotificationSettings notifications;

  String get handle => '@$username';
  bool get hasPhoto => photoUrl.trim().isNotEmpty;
  bool get isVisibleOnline => isUserEffectivelyOnline(
    isOnline: isOnline,
    showOnlineStatus: privacy.showOnlineStatus,
    lastSeen: lastSeen,
  );

  factory UserProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return UserProfile(
      uid: (data['uid'] as String?) ?? doc.id,
      displayName: (data['displayName'] as String?) ?? 'Convo User',
      username: (data['username'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      photoUrl: (data['photoUrl'] as String?) ?? '',
      photoPublicId: (data['photoPublicId'] as String?) ?? '',
      bio: (data['bio'] as String?) ?? '',
      qrToken: (data['qrToken'] as String?) ?? '',
      isOnline: (data['isOnline'] as bool?) ?? false,
      privacy: PrivacySettings.fromMap(
        data['privacy'] as Map<String, dynamic>?,
      ),
      notifications: NotificationSettings.fromMap(data['notifications']),
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  UserProfile copyWith({
    String? displayName,
    String? username,
    String? email,
    String? photoUrl,
    String? photoPublicId,
    String? bio,
    String? qrToken,
    bool? isOnline,
    DateTime? lastSeen,
    DateTime? createdAt,
    DateTime? updatedAt,
    PrivacySettings? privacy,
    NotificationSettings? notifications,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      photoPublicId: photoPublicId ?? this.photoPublicId,
      bio: bio ?? this.bio,
      qrToken: qrToken ?? this.qrToken,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      privacy: privacy ?? this.privacy,
      notifications: notifications ?? this.notifications,
    );
  }
}