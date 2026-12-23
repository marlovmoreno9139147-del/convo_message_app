import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/constants/cloudinary_config.dart';
import '../../../core/services/cloudinary_service.dart';
import '../models/blocked_user.dart';
import '../models/notification_settings.dart';
import '../models/privacy_settings.dart';
import '../models/user_profile.dart';
import '../utils/profile_validators.dart';
import '../utils/qr_payload.dart';

class ProfileFailure implements Exception {
  const ProfileFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class _UsernameTakenRetry implements Exception {}

class ProfileService {
  static const int maxPhotoBytes = 5 * 1024 * 1024; // 5 MB
  static const Map<String, String> _allowedExtensions = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };
  static const Set<String> _allowedPrivacyKeys = {
    'showOnlineStatus',
    'readReceipts',
    'discoverableInSearch',
    'allowQrDiscovery',
    'messageAudience',
    'storyAudience',
    'photoAudience',
    'groupInviteAudience',
  };
  static const Set<String> _allowedNotificationKeys = {
    'enabled',
    'messages',
    'groupMessages',
    'friendRequests',
    'stories',
    'showPreviews',
    'sound',
    'vibration',
  };

  CollectionReference<Map<String, dynamic>> _blockedUsers(String uid) =>
      _users.doc(uid).collection('blockedUsers');

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final CloudinaryService _cloudinary = CloudinaryService();

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');
  CollectionReference<Map<String, dynamic>> get _qrTokens =>
      _db.collection('qr_tokens');

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const ProfileFailure(
        'You must be signed in to update your profile.',
      );
    }
    return user;
  }

  /// Real-time profile stream for ProfileScreen and HomeHeader.
  Stream<UserProfile?> streamProfile(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return UserProfile.fromFirestore(doc);
    });
  }

  /// Fetches the profile once, returning null if it has not been created yet.
  Future<UserProfile?> fetchProfile(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserProfile.fromFirestore(doc);
  }

  /// Idempotently creates `users/{uid}`, reserves its initial `@username`,
  /// and registers its `qr_tokens/{token}` lookup doc.
  Future<UserProfile> ensureUserProfile(User user) async {
    try {
      final existing = await _users.doc(user.uid).get();
      if (existing.exists && existing.data() != null) {
        return UserProfile.fromFirestore(existing);
      }

      final displayName = _resolveInitialDisplayName(user);
      final qrToken = QrPayload.generateToken();

      for (int attempt = 0; attempt < 5; attempt++) {
        final candidate = ProfileValidators.buildInitialUsername(
          displayName: user.displayName,
          email: user.email,
          addRandomSuffix: attempt > 0,
        );

        try {
          return await _db.runTransaction<UserProfile>((tx) async {
            final userRef = _users.doc(user.uid);
            final userSnap = await tx.get(userRef);
            if (userSnap.exists && userSnap.data() != null) {
              return UserProfile.fromFirestore(userSnap);
            }

            final usernameRef = _usernames.doc(candidate);
            final usernameSnap = await tx.get(usernameRef);
            if (usernameSnap.exists) {
              throw _UsernameTakenRetry();
            }

            tx.set(usernameRef, {
              'uid': user.uid,
              'createdAt': FieldValue.serverTimestamp(),
            });

            tx.set(_qrTokens.doc(qrToken), {
              'uid': user.uid,
              'createdAt': FieldValue.serverTimestamp(),
            });

            tx.set(userRef, {
              'uid': user.uid,
              'displayName': displayName,
              'displayNameLower': displayName.toLowerCase(),
              'username': candidate,
              'bio': '',
              'email': user.email ?? '',
              'photoUrl': user.photoURL ?? '',
              'photoPublicId': '',
              'qrToken': qrToken,
              'privacy': const PrivacySettings().toMap(),
              'notifications': const NotificationSettings().toMap(),
              'isOnline': true,
              'lastSeen': FieldValue.serverTimestamp(),
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });

            return UserProfile(
              uid: user.uid,
              displayName: displayName,
              username: candidate,
              email: user.email ?? '',
              photoUrl: user.photoURL ?? '',
              bio: '',
              qrToken: qrToken,
              isOnline: true,
            );
          });
        } on _UsernameTakenRetry {
          continue;
        }
      }

      throw const ProfileFailure(
        'Could not assign a unique username. Please try again.',
      );
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Checks live availability for debounced username input feedback in UI.
  Future<bool> isUsernameAvailable(
    String rawUsername, {
    required String currentUid,
  }) async {
    final normalized = ProfileValidators.normalizeUsername(rawUsername);
    if (ProfileValidators.validateUsername(normalized) != null) {
      return false;
    }

    try {
      final doc = await _usernames.doc(normalized).get();
      if (!doc.exists) return true;
      return (doc.data()?['uid'] as String?) == currentUid;
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Atomically updates name, username (releasing the old handle), and optional bio,
  /// then mirrors `displayName` to Firebase Auth.
  Future<void> updateProfile({
    required String displayName,
    required String username,
    String? bio,
  }) async {
    final user = _requireUser();

    final nameError = ProfileValidators.validateDisplayName(displayName);
    if (nameError != null) throw ProfileFailure(nameError);

    final usernameError = ProfileValidators.validateUsername(username);
    if (usernameError != null) throw ProfileFailure(usernameError);

    if (bio != null) {
      final bioError = ProfileValidators.validateBio(bio);
      if (bioError != null) throw ProfileFailure(bioError);
    }

    final cleanName = displayName.trim();
    final newUsername = ProfileValidators.normalizeUsername(username);
    final cleanBio = bio?.trim();

    try {
      await _db.runTransaction<void>((tx) async {
        final userRef = _users.doc(user.uid);
        final userSnap = await tx.get(userRef);

        if (!userSnap.exists || userSnap.data() == null) {
          throw const ProfileFailure(
            'Profile not found. Please reload and try again.',
          );
        }

        final oldUsername = ((userSnap.data()!['username'] as String?) ?? '')
            .toLowerCase();
        final usernameChanged = oldUsername != newUsername;

        if (usernameChanged) {
          final newUsernameRef = _usernames.doc(newUsername);
          final newUsernameSnap = await tx.get(newUsernameRef);
          final ownerUid = newUsernameSnap.data()?['uid'] as String?;
          if (newUsernameSnap.exists && ownerUid != user.uid) {
            throw const ProfileFailure('That username is already taken.');
          }

          tx.set(newUsernameRef, {
            'uid': user.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          if (oldUsername.isNotEmpty) {
            tx.delete(_usernames.doc(oldUsername));
          }
        }

        final updates = <String, Object?>{
          'displayName': cleanName,
          'displayNameLower': cleanName.toLowerCase(),
          'username': newUsername,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (cleanBio != null) {
          updates['bio'] = cleanBio;
        }

        tx.update(userRef, updates);
      });

      if (user.displayName != cleanName) {
        try {
          await user.updateDisplayName(cleanName);
        } catch (e) {
          debugPrint('Auth displayName sync warning: $e');
        }
      }
    } on ProfileFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Uploads gallery-selected image bytes to Cloudinary, saves `photoUrl` and
  /// `photoPublicId` in Firestore, and mirrors `photoURL` to Firebase Auth.
  Future<String> uploadProfilePhoto({
    required Uint8List bytes,
    required String contentType,
  }) async {
    final user = _requireUser();

    if (bytes.isEmpty) {
      throw const ProfileFailure('Selected image is empty.');
    }
    if (bytes.length > maxPhotoBytes) {
      throw const ProfileFailure('Image must be smaller than 5 MB.');
    }

    final normalizedType = contentType.trim().toLowerCase();
    final ext = _allowedExtensions[normalizedType];
    if (ext == null) {
      throw const ProfileFailure('Only JPEG, PNG, or WebP images are allowed.');
    }

    try {
      final upload = await _cloudinary.uploadImage(
        bytes: bytes,
        uploadPreset: CloudinaryConfig.avatarUploadPreset,
        filename: '${user.uid}_avatar.$ext',
        folder: 'convo/avatars',
      );

      await _users.doc(user.uid).update({
        'photoUrl': upload.secureUrl,
        'photoPublicId': upload.publicId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      try {
        await user.updatePhotoURL(upload.secureUrl);
      } catch (e) {
        debugPrint('Auth photoURL sync warning: $e');
      }

      return upload.secureUrl;
    } on CloudinaryFailure catch (e) {
      throw ProfileFailure(e.message);
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Clears the profile photo reference in Firestore and Firebase Auth.
  /// Note: Unsigned Cloudinary presets cannot delete remote assets from the
  /// client because deletion requires your API Secret (keep that server-side).
  Future<void> removeProfilePhoto() async {
    final user = _requireUser();

    try {
      await _users.doc(user.uid).update({
        'photoUrl': '',
        'photoPublicId': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      try {
        await user.updatePhotoURL(null);
      } catch (e) {
        debugPrint('Auth photoURL clear warning: $e');
      }
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Atomically deletes `usernames/{username}`, `qr_tokens/{qrToken}`, and
  /// `users/{uid}`. Requires owner delete permission on those collections.
  Future<void> deleteProfileData(String uid) async {
    try {
      await _db.runTransaction<void>((tx) async {
        final userRef = _users.doc(uid);
        final userSnap = await tx.get(userRef);
        if (!userSnap.exists) return;

        final data = userSnap.data() ?? const <String, dynamic>{};
        final username = ((data['username'] as String?) ?? '').toLowerCase();
        final qrToken = ((data['qrToken'] as String?) ?? '').trim();

        DocumentReference? qrTokenRef;
        bool deleteQrToken = false;
        if (qrToken.isNotEmpty) {
          qrTokenRef = _qrTokens.doc(qrToken);
          final qrTokenSnap = await tx.get(qrTokenRef);
          final qrTokenData = qrTokenSnap.data() as Map<String, dynamic>?;
          deleteQrToken =
              qrTokenSnap.exists &&
              (qrTokenData?['uid'] as String?) == uid;
        }

        if (username.isNotEmpty) {
          tx.delete(_usernames.doc(username));
        }
        if (deleteQrToken && qrTokenRef != null) {
          tx.delete(qrTokenRef);
        }
        tx.delete(userRef);
      });
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Updates a single key inside `users/{uid}.privacy` using dot notation
  /// (creates the map automatically if the user doc predates Privacy).
  Future<void> updatePrivacySetting({
    required String key,
    required Object value,
  }) async {
    if (!_allowedPrivacyKeys.contains(key)) {
      throw ProfileFailure('Unsupported privacy setting: $key');
    }

    final user = _requireUser();
    try {
      await _users.doc(user.uid).update({
        'privacy.$key': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Updates a single toggle inside `users/{uid}.notifications` using dot
  /// notation (creates the map automatically if the user doc predates it).
  Future<void> updateNotificationSetting({
    required String key,
    required bool value,
  }) async {
    if (!_allowedNotificationKeys.contains(key)) {
      throw ProfileFailure('Unsupported notification setting: $key');
    }

    final user = _requireUser();
    try {
      await _users.doc(user.uid).update({
        'notifications.$key': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Ensures `users/{uid}.qrToken` and its `qr_tokens/{token}` lookup doc both
  /// exist (backfilling the lookup doc for older accounts automatically).
  Future<String> ensureQrToken() async {
    final user = _requireUser();
    final userRef = _users.doc(user.uid);

    try {
      return await _db.runTransaction<String>((tx) async {
        final snap = await tx.get(userRef);
        final existing = (snap.data()?['qrToken'] as String?)?.trim() ?? '';

        if (existing.isNotEmpty) {
          final existingTokenRef = _qrTokens.doc(existing);
          final existingTokenSnap = await tx.get(existingTokenRef);
          if (existingTokenSnap.exists &&
              (existingTokenSnap.data()?['uid'] as String?) == user.uid) {
            return existing;
          }
          if (!existingTokenSnap.exists) {
            tx.set(existingTokenRef, {
              'uid': user.uid,
              'createdAt': FieldValue.serverTimestamp(),
            });
            return existing;
          }
        }

        final newToken = QrPayload.generateToken();
        tx.set(userRef, {
          'qrToken': newToken,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        tx.set(_qrTokens.doc(newToken), {
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return newToken;
      });
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Rotates `users/{uid}.qrToken` and deletes the old `qr_tokens/{oldToken}`
  /// mapping so previously shared QR codes stop working immediately.
  Future<String> resetQrToken() async {
    final user = _requireUser();
    final userRef = _users.doc(user.uid);

    try {
      return await _db.runTransaction<String>((tx) async {
        final snap = await tx.get(userRef);
        final oldToken = (snap.data()?['qrToken'] as String?)?.trim() ?? '';
        final oldTokenRef = oldToken.isNotEmpty
            ? _qrTokens.doc(oldToken)
            : null;
        final oldTokenSnap = oldTokenRef != null
            ? await tx.get(oldTokenRef)
            : null;

        final newToken = QrPayload.generateToken();

        if (oldTokenRef != null &&
            oldTokenSnap != null &&
            oldTokenSnap.exists &&
            (oldTokenSnap.data()?['uid'] as String?) == user.uid) {
          tx.delete(oldTokenRef);
        }

        tx.set(userRef, {
          'qrToken': newToken,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        tx.set(_qrTokens.doc(newToken), {
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return newToken;
      });
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Resolves a scanned token to `(uid, profile)` or returns null if invalid,
  /// expired/reset, or deleted.
  Future<(String uid, UserProfile profile)?> resolveQrToken(
    String token,
  ) async {
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) return null;

    try {
      final tokenSnap = await _qrTokens.doc(cleanToken).get();
      if (!tokenSnap.exists) return null;

      final uid = (tokenSnap.data()?['uid'] as String?)?.trim() ?? '';
      if (uid.isEmpty) return null;

      final userSnap = await _users.doc(uid).get();
      if (!userSnap.exists || userSnap.data() == null) return null;

      return (uid, UserProfile.fromFirestore(userSnap));
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  /// Real-time stream of accounts blocked by [uid].
  Stream<List<BlockedUser>> streamBlockedUsers(String uid) {
    return _blockedUsers(uid)
        .orderBy('blockedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(BlockedUser.fromFirestore).toList());
  }

  /// Removes [blockedUid] from the signed-in user's `blockedUsers` subcollection.
  Future<void> unblockUser(String blockedUid) async {
    final user = _requireUser();
    try {
      await _blockedUsers(user.uid).doc(blockedUid).delete();
    } on FirebaseException catch (e) {
      throw ProfileFailure(_mapFirebaseError(e));
    }
  }

  String _resolveInitialDisplayName(User user) {
    final name = user.displayName?.trim();
    if (name != null && name.length >= ProfileValidators.minDisplayNameLength) {
      return name.length > ProfileValidators.maxDisplayNameLength
          ? name.substring(0, ProfileValidators.maxDisplayNameLength)
          : name;
    }

    final email = user.email?.trim();
    if (email != null && email.contains('@')) {
      final prefix = email.split('@').first;
      if (prefix.length >= ProfileValidators.minDisplayNameLength) {
        return prefix.length > ProfileValidators.maxDisplayNameLength
            ? prefix.substring(0, ProfileValidators.maxDisplayNameLength)
            : prefix;
      }
    }
    return 'Convo User';
  }

  String _mapFirebaseError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You do not have permission to update this profile.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'aborted':
        return 'Another update happened at the same time. Please try again.';
      default:
        return e.message ?? 'Could not update profile. Please try again.';
    }
  }
}