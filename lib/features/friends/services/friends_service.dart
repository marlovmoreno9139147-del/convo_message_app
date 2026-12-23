import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../profile/models/user_profile.dart';
import '../models/friend_entry.dart';
import '../models/friend_request.dart';
import '../models/story_item.dart';

class FriendsFailure implements Exception {
  const FriendsFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class FriendsService {
  FriendsService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static const int maxStoryCaptionLength = 160;
  static const int _whereInChunkSize = 30;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String? get _currentUid => _auth.currentUser?.uid;

  static String pairIdFor(String uidA, String uidB) {
    return uidA.compareTo(uidB) < 0 ? '${uidA}_$uidB' : '${uidB}_$uidA';
  }

  CollectionReference<Map<String, dynamic>> _friendsRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('friends');

  CollectionReference<Map<String, dynamic>> get _requestsRef =>
      _firestore.collection('friend_requests');

  CollectionReference<Map<String, dynamic>> get _storiesRef =>
      _firestore.collection('stories');

  Stream<List<FriendEntry>> streamFriends() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <FriendEntry>[]);

    return _friendsRef(uid).snapshots().map((snap) {
      final list = snap.docs.map(FriendEntry.fromDoc).toList();
      list.sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
      return list;
    });
  }

  Stream<Set<String>> streamBlockedUids() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <String>{});

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('blockedUsers')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  Stream<List<FriendRequest>> streamIncomingRequests() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <FriendRequest>[]);

    return _requestsRef
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(FriendRequest.fromDoc).toList();
          list.sort((a, b) {
            final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return right.compareTo(left);
          });
          return list;
        });
  }

  Stream<List<FriendRequest>> streamOutgoingRequests() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <FriendRequest>[]);

    return _requestsRef
        .where('fromUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
          final list = snap.docs.map(FriendRequest.fromDoc).toList();
          list.sort((a, b) {
            final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return right.compareTo(left);
          });
          return list;
        });
  }

  /// Queries stories visible to the signed-in user and filters expired items
  /// client-side so no extra composite index is required out of the box.
  Stream<List<StoryItem>> streamActiveStories() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <StoryItem>[]);

    return _storiesRef
        .where('viewerUids', arrayContains: uid)
        .snapshots()
        .map((snap) {
          final now = DateTime.now();
          final items = snap.docs
              .map(StoryItem.fromDoc)
              .where((item) => item.imageUrl.isNotEmpty && !item.isExpired(now))
              .toList();
          items.sort((a, b) {
            final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return left.compareTo(right);
          });
          return items;
        });
  }

  /// Streams live `users/{uid}` presence docs in chunks of 30 (`whereIn` cap).
  Stream<Map<String, FriendPresence>> streamProfilesMap(List<String> uids) {
    final unique = uids.where((id) => id.trim().isNotEmpty).toSet().toList()
      ..sort();
    if (unique.isEmpty) {
      return Stream.value(const <String, FriendPresence>{});
    }

    final chunks = <List<String>>[];
    for (var i = 0; i < unique.length; i += _whereInChunkSize) {
      final end = (i + _whereInChunkSize).clamp(0, unique.length);
      chunks.add(unique.sublist(i, end));
    }

    late final StreamController<Map<String, FriendPresence>> controller;
    final chunkResults = <int, Map<String, FriendPresence>>{};
    final subs =
        <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

    void emitMerged() {
      if (controller.isClosed) return;
      final merged = <String, FriendPresence>{};
      for (final map in chunkResults.values) {
        merged.addAll(map);
      }
      controller.add(merged);
    }

    controller = StreamController<Map<String, FriendPresence>>.broadcast(
      onListen: () {
        for (var i = 0; i < chunks.length; i++) {
          final index = i;
          final sub = _firestore
              .collection('users')
              .where(FieldPath.documentId, whereIn: chunks[index])
              .snapshots()
              .listen(
                (snap) {
                  chunkResults[index] = {
                    for (final doc in snap.docs)
                      doc.id: FriendPresence.fromDoc(doc),
                  };
                  emitMerged();
                },
                onError: controller.addError,
              );
          subs.add(sub);
        }
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }

  Future<Map<String, dynamic>> _buildUserSnapshot(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    final data = doc.data();
    final authUser = _auth.currentUser;
    final isMe = authUser?.uid == uid;

    final displayName = (data?['displayName'] as String?)?.trim();
    final fallbackName = isMe
        ? (authUser?.displayName?.trim().isNotEmpty == true
              ? authUser!.displayName!.trim()
              : (authUser?.email?.split('@').first.trim() ?? 'Convo User'))
        : 'Convo User';

    return {
      'displayName': (displayName != null && displayName.isNotEmpty)
          ? displayName
          : fallbackName,
      'username': (data?['username'] as String?)?.trim() ?? '',
      'photoUrl': (data?['photoUrl'] as String?)?.trim() ?? '',
    };
  }

  Future<void> sendFriendRequest(UserProfile target) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to send friend requests.');
    }
    if (target.uid == uid) {
      throw const FriendsFailure('You cannot add yourself as a friend.');
    }

    final reqRef = _requestsRef.doc(pairIdFor(uid, target.uid));
    try {
      final existing = await reqRef.get();
      final myInfo = await _buildUserSnapshot(uid);
      final targetInfo = {
        'displayName': target.displayName,
        'username': target.username,
        'photoUrl': target.hasPhoto ? target.photoUrl : '',
      };

      if (!existing.exists) {
        await reqRef.set({
          'fromUid': uid,
          'toUid': target.uid,
          'status': 'pending',
          'fromInfo': myInfo,
          'toInfo': targetInfo,
          'createdAt': FieldValue.serverTimestamp(),
          'respondedAt': null,
        });
        return;
      }

      final currentStatus = existing.data()?['status'] as String?;
      if (currentStatus == 'accepted') {
        throw const FriendsFailure('You are already friends.');
      }
      if (currentStatus == 'pending') {
        throw const FriendsFailure('A friend request is already pending.');
      }

      await reqRef.update({
        'fromUid': uid,
        'toUid': target.uid,
        'status': 'pending',
        'fromInfo': myInfo,
        'toInfo': targetInfo,
        'createdAt': FieldValue.serverTimestamp(),
        'respondedAt': null,
      });
    } on FriendsFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not send friend request.');
    }
  }

  Future<void> acceptFriendRequest(FriendRequest request) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to manage friend requests.');
    }
    if (request.toUid != uid) {
      throw const FriendsFailure('Only the recipient can accept this request.');
    }

    try {
      final myInfo = await _buildUserSnapshot(uid);
      final senderInfo = await _buildUserSnapshot(request.fromUid);
      final batch = _firestore.batch();

      batch.update(_requestsRef.doc(request.id), {
        'status': 'accepted',
        'respondedAt': FieldValue.serverTimestamp(),
      });

      batch.set(_friendsRef(uid).doc(request.fromUid), {
        'uid': request.fromUid,
        'displayName': senderInfo['displayName'],
        'username': senderInfo['username'],
        'photoUrl': senderInfo['photoUrl'],
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(_friendsRef(request.fromUid).doc(uid), {
        'uid': uid,
        'displayName': myInfo['displayName'],
        'username': myInfo['username'],
        'photoUrl': myInfo['photoUrl'],
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not accept friend request.');
    }
  }

  Future<void> declineFriendRequest(FriendRequest request) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to manage friend requests.');
    }

    try {
      await _requestsRef.doc(request.id).update({
        'status': 'declined',
        'respondedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not decline friend request.');
    }
  }

  Future<void> cancelFriendRequest(FriendRequest request) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to cancel friend requests.');
    }

    try {
      await _requestsRef.doc(request.id).delete();
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not cancel friend request.');
    }
  }

  Future<void> removeFriend(String friendUid) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to remove friends.');
    }

    try {
      final batch = _firestore.batch();
      batch.delete(_friendsRef(uid).doc(friendUid));
      batch.delete(_friendsRef(friendUid).doc(uid));
      batch.delete(_requestsRef.doc(pairIdFor(uid, friendUid)));
      await batch.commit();
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not remove friend.');
    }
  }

  /// Creates an image-only 24-hour story visible to current friends and author.
  /// Call after uploading an existing image picked from the gallery.
  Future<void> createImageStory({
    required String imageUrl,
    required List<String> friendUids,
    String caption = '',
  }) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to share a story.');
    }

    final cleanUrl = imageUrl.trim();
    if (cleanUrl.isEmpty) {
      throw const FriendsFailure('Please select an image first.');
    }

    final cleanCaption = caption.trim();
    if (cleanCaption.length > maxStoryCaptionLength) {
      throw const FriendsFailure(
        'Caption must be $maxStoryCaptionLength characters or fewer.',
      );
    }

    try {
      final myInfo = await _buildUserSnapshot(uid);
      final viewerSet = <String>{uid, ...friendUids};
      final expiresAt = DateTime.now().add(const Duration(hours: 24));

      await _storiesRef.add({
        'authorUid': uid,
        'authorName': myInfo['displayName'],
        'authorPhotoUrl': myInfo['photoUrl'],
        'imageUrl': cleanUrl,
        'caption': cleanCaption,
        'viewerUids': viewerSet.toList(),
        'viewedBy': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
      });
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not post story.');
    }
  }

  Future<void> markStoryViewed(String storyId) async {
    final uid = _currentUid;
    if (uid == null) return;

    try {
      await _storiesRef.doc(storyId).update({
        'viewedBy': FieldValue.arrayUnion([uid]),
      });
    } on FirebaseException {
      // Non-blocking: viewing should still succeed even if mark-read fails.
    }
  }

  Future<void> deleteStory(String storyId) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to delete a story.');
    }

    try {
      await _storiesRef.doc(storyId).delete();
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not delete story.');
    }
  }
}