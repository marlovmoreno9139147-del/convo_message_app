import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../profile/models/user_profile.dart';

class UserDiscoveryFailure implements Exception {
  const UserDiscoveryFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class UserDiscoveryService {
  UserDiscoveryService({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  /// Strips leading `@` symbols, trims whitespace, and lowercases for lookup.
  static String normalizeQuery(String raw) =>
      raw.trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');

  /// Loads up to [limit] suggested Convo users, excluding yourself, blocked
  /// accounts, and users who turned off search visibility.
  Future<List<UserProfile>> fetchSuggestedUsers({int limit = 30}) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const UserDiscoveryFailure('Please sign in to browse people.');
    }

    try {
      final results = await Future.wait([
        _users.limit(limit).get(),
        _fetchBlockedUids(currentUid),
      ]);

      final snapshot = results[0]
          as QuerySnapshot<Map<String, dynamic>>;
      final blockedUids = results[1] as Set<String>;

      final users = _filterAndSort(
        snapshot.docs.map(UserProfile.fromFirestore),
        currentUid: currentUid,
        blockedUids: blockedUids,
      );
      return users;
    } on FirebaseException catch (e) {
      throw UserDiscoveryFailure(_mapFirebaseError(e));
    }
  }

  /// Searches users by display name or `@username` prefix, honoring
  /// `privacy.discoverableInSearch` and excluding blocked accounts.
  Future<List<UserProfile>> searchUsers(
    String rawQuery, {
    int limit = 25,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const UserDiscoveryFailure('Please sign in to search for people.');
    }

    final query = normalizeQuery(rawQuery);
    if (query.isEmpty) return const [];

    try {
      final upperBound = '$query\uf8ff';
      final futures = <Future<QuerySnapshot<Map<String, dynamic>>>>[
        _users
            .where('displayNameLower', isGreaterThanOrEqualTo: query)
            .where('displayNameLower', isLessThanOrEqualTo: upperBound)
            .limit(limit)
            .get(),
        if (!query.contains(' '))
          _users
              .where('username', isGreaterThanOrEqualTo: query)
              .where('username', isLessThanOrEqualTo: upperBound)
              .limit(limit)
              .get(),
      ];

      final snapshotsFuture = Future.wait(futures);
      final blockedFuture = _fetchBlockedUids(currentUid);

      final snapshots = await snapshotsFuture;
      final blockedUids = await blockedFuture;

      final mergedByUid = <String, UserProfile>{};
      for (final snap in snapshots) {
        for (final doc in snap.docs) {
          final profile = UserProfile.fromFirestore(doc);
          mergedByUid[profile.uid] = profile;
        }
      }

      return _filterAndSort(
        mergedByUid.values,
        currentUid: currentUid,
        blockedUids: blockedUids,
      );
    } on FirebaseException catch (e) {
      throw UserDiscoveryFailure(_mapFirebaseError(e));
    }
  }

  Future<Set<String>> _fetchBlockedUids(String currentUid) async {
    try {
      final snap = await _users.doc(currentUid).collection('blockedUsers').get();
      return snap.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      debugPrint('Blocked users lookup skipped: $e');
      return const <String>{};
    }
  }

  List<UserProfile> _filterAndSort(
    Iterable<UserProfile> candidates, {
    required String currentUid,
    required Set<String> blockedUids,
  }) {
    final filtered = candidates.where((user) {
      if (user.uid == currentUid) return false;
      if (blockedUids.contains(user.uid)) return false;
      if (!user.privacy.discoverableInSearch) return false;
      return true;
    }).toList();

    filtered.sort((a, b) {
      final aOnline = a.isOnline && a.privacy.showOnlineStatus;
      final bOnline = b.isOnline && b.privacy.showOnlineStatus;
      if (aOnline != bOnline) return aOnline ? -1 : 1;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });

    return filtered;
  }

  String _mapFirebaseError(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' =>
        'Permission denied. Check your Firestore rules for users.',
      'unavailable' ||
      'network-request-failed' => 'Network error. Check your connection.',
      _ => e.message ?? 'Could not load people right now.',
    };
  }
}