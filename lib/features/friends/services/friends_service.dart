import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/cloudinary_config.dart';
import '../../../core/services/cloudinary_service.dart';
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
    CloudinaryService? cloudinary,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _cloudinary = cloudinary ?? CloudinaryService();

  static const int maxStoryCaptionLength = 160;
  static const int maxStoryImageBytes = 5 * 1024 * 1024; // 5 MB
  static const int _whereInChunkSize = 30;
  static const Map<String, String> _allowedStoryExtensions = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final CloudinaryService _cloudinary;

  String? get _currentUid => _auth.currentUser?.uid;

  static String pairIdFor(String uidA, String uidB) {
    return uidA.compareTo(uidB) < 0 ? '${uidA}_$uidB' : '${uidB}_$uidA';
  }

  CollectionReference<Map<String, dynamic>> _friendsRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('friends');

  CollectionReference<Map<String, dynamic>> _mutedStoriesRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('mutedStoryUsers');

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

  /// Streams the live relationship status between the signed-in user and
  /// [peerUid]. Waits for initial snapshots before emitting so UI tags do not
  /// flicker from "not friends" to "friends" on open.
  Stream<FriendRelationship> streamFriendRelationship(String peerUid) {
    final uid = _currentUid;
    final cleanPeerUid = peerUid.trim();
    if (uid == null || cleanPeerUid.isEmpty || cleanPeerUid == uid) {
      return Stream.value(FriendRelationship.none);
    }

    final friendDocRef = _friendsRef(uid).doc(cleanPeerUid);
    final reqDocRef = _requestsRef.doc(pairIdFor(uid, cleanPeerUid));

    late final StreamController<FriendRelationship> controller;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? friendSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? reqSub;

    bool friendResolved = false;
    bool reqResolved = false;
    bool hasFriendDoc = false;
    Map<String, dynamic>? reqData;

    void emitIfReady() {
      if (controller.isClosed || !friendResolved || !reqResolved) return;
      if (hasFriendDoc) {
        controller.add(FriendRelationship.friends);
        return;
      }

      final reqStatus = reqData?['status'] as String?;
      if (reqStatus == 'accepted') {
        controller.add(FriendRelationship.friends);
        return;
      }
      if (reqStatus == 'pending') {
        controller.add(
          reqData?['fromUid'] == uid
              ? FriendRelationship.outgoingPending
              : FriendRelationship.incomingPending,
        );
        return;
      }
      controller.add(FriendRelationship.none);
    }

    controller = StreamController<FriendRelationship>.broadcast(
      onListen: () {
        friendSub = friendDocRef.snapshots().listen(
          (doc) {
            hasFriendDoc = doc.exists;
            friendResolved = true;
            emitIfReady();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );

        reqSub = reqDocRef.snapshots().listen(
          (doc) {
            reqData = doc.exists ? doc.data() : null;
            reqResolved = true;
            emitIfReady();
          },
          onError: (_) {
            // Fall back to the friends subcollection if rules disallow reading
            // a missing friend_requests doc.
            reqData = null;
            reqResolved = true;
            emitIfReady();
          },
        );
      },
      onCancel: () async {
        await friendSub?.cancel();
        await reqSub?.cancel();
        friendSub = null;
        reqSub = null;
      },
    );

    return controller.stream;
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

    return _storiesRef.where('viewerUids', arrayContains: uid).snapshots().map((
      snap,
    ) {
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
    final subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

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
              .listen((snap) {
                chunkResults[index] = {
                  for (final doc in snap.docs)
                    doc.id: FriendPresence.fromDoc(doc),
                };
                emitMerged();
              }, onError: controller.addError);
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

  /// Streams the signed-in user's muted story author UIDs.
  Stream<Set<String>> streamMutedStoryUids() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <String>{});

    return _mutedStoriesRef(uid)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.id).toSet());
  }

  /// Streams full metadata for muted story authors so viewers can unmute them.
  Stream<List<MutedStoryUser>> streamMutedStoryUsers() {
    final uid = _currentUid;
    if (uid == null) return Stream.value(const <MutedStoryUser>[]);

    return _mutedStoriesRef(uid).snapshots().map((snap) {
      final list = snap.docs.map(MutedStoryUser.fromDoc).toList();
      list.sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
      return list;
    });
  }

  /// Streams a single story document live for real-time views and reactions.
  Stream<StoryItem?> streamStory(String storyId) {
    if (storyId.trim().isEmpty) return Stream.value(null);
    return _storiesRef.doc(storyId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return StoryItem.fromDoc(doc);
    });
  }

  /// Uploads gallery-picked image bytes for a story to Cloudinary.
  Future<String> uploadStoryImage({
    required Uint8List bytes,
    required String contentType,
  }) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to share a story.');
    }
    if (bytes.isEmpty) {
      throw const FriendsFailure('Selected image is empty.');
    }
    if (bytes.length > maxStoryImageBytes) {
      throw const FriendsFailure('Image must be smaller than 5 MB.');
    }

    final normalizedType = contentType.trim().toLowerCase();
    final ext = _allowedStoryExtensions[normalizedType];
    if (ext == null) {
      throw const FriendsFailure('Only JPEG, PNG, or WebP images are allowed.');
    }

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final upload = await _cloudinary.uploadImage(
        bytes: bytes,
        uploadPreset: CloudinaryConfig.storyUploadPreset,
        filename: '${uid}_story_$timestamp.$ext',
        folder: 'convo/stories',
      );
      return upload.secureUrl;
    } on CloudinaryFailure catch (e) {
      throw FriendsFailure(e.message);
    } catch (_) {
      throw const FriendsFailure('Could not upload story image.');
    }
  }

  /// Creates an image-only 24-hour story visible to current friends and author.
  /// Call after uploading an existing image picked from the gallery.
  /// When [friendUids] is omitted, fetches the user's current friends list.
  Future<void> createImageStory({
    required String imageUrl,
    List<String>? friendUids,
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
      final resolvedFriends =
          friendUids ??
          (await _friendsRef(uid).get()).docs.map((doc) => doc.id).toList();
      final myInfo = await _buildUserSnapshot(uid);
      final viewerSet = <String>{uid, ...resolvedFriends};
      final expiresAt = DateTime.now().add(const Duration(hours: 24));

      await _storiesRef.add({
        'authorUid': uid,
        'authorName': myInfo['displayName'],
        'authorPhotoUrl': myInfo['photoUrl'],
        'imageUrl': cleanUrl,
        'caption': cleanCaption,
        'viewerUids': viewerSet.toList(),
        'viewedBy': <String>[],
        'viewedAtBy': <String, dynamic>{},
        'reactions': <String, dynamic>{},
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(expiresAt),
      });
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not post story.');
    }
  }

  /// Records a view timestamp for non-author viewers.
  Future<void> markStoryViewed(String storyId, {String? authorUid}) async {
    final uid = _currentUid;
    if (uid == null || storyId.trim().isEmpty) return;
    if (authorUid != null && authorUid == uid) return;

    try {
      await _storiesRef.doc(storyId).update({
        'viewedBy': FieldValue.arrayUnion([uid]),
        'viewedAtBy.$uid': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // Non-blocking: viewing should still succeed even if mark-read fails.
    }
  }

  /// Sets, changes, or clears (when `null`) the viewer's reaction on a story.
  Future<void> setStoryReaction({
    required String storyId,
    required StoryReactionType? reaction,
  }) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to react to stories.');
    }
    if (storyId.trim().isEmpty) return;

    try {
      await _storiesRef.doc(storyId).update({
        'reactions.$uid': reaction == null
            ? FieldValue.delete()
            : reaction.value,
      });
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not save reaction.');
    }
  }

  /// Mutes all stories from [authorUid] for the signed-in viewer only.
  Future<void> muteStoryAuthor({
    required String authorUid,
    String displayName = '',
    String photoUrl = '',
  }) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to mute stories.');
    }
    final cleanAuthorUid = authorUid.trim();
    if (cleanAuthorUid.isEmpty || cleanAuthorUid == uid) return;

    try {
      await _mutedStoriesRef(uid).doc(cleanAuthorUid).set({
        'uid': cleanAuthorUid,
        'displayName': displayName.trim().isNotEmpty
            ? displayName.trim()
            : 'Convo User',
        'photoUrl': photoUrl.trim(),
        'mutedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not mute stories.');
    }
  }

  /// Restores visibility of stories from [authorUid].
  Future<void> unmuteStoryAuthor(String authorUid) async {
    final uid = _currentUid;
    if (uid == null) {
      throw const FriendsFailure('Sign in to manage muted stories.');
    }
    final cleanAuthorUid = authorUid.trim();
    if (cleanAuthorUid.isEmpty) return;

    try {
      await _mutedStoriesRef(uid).doc(cleanAuthorUid).delete();
    } on FirebaseException catch (e) {
      throw FriendsFailure(e.message ?? 'Could not unmute stories.');
    }
  }

  /// Deletes expired stories owned by the signed-in user so 24-hour stories
  /// are cleaned up automatically without requiring a backend cron job.
  Future<void> cleanupExpiredOwnStories() async {
    final uid = _currentUid;
    if (uid == null) return;

    try {
      final snap = await _storiesRef.where('authorUid', isEqualTo: uid).get();
      final now = DateTime.now();
      final expiredDocs = snap.docs
          .where((doc) => StoryItem.fromDoc(doc).isExpired(now))
          .toList();
      if (expiredDocs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in expiredDocs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } on FirebaseException {
      // Non-blocking background cleanup.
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
