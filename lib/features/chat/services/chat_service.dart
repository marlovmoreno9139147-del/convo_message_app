import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/constants/cloudinary_config.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../profile/models/user_profile.dart';
import '../models/chat_message.dart';
import '../models/chat_thread.dart';
import '../models/chat_preference.dart';
import '../models/chat_theme_option.dart';
import '../../../core/utils/url_utils.dart';
import '../models/message_attachment.dart';

class ChatFailure implements Exception {
  const ChatFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class ChatService {
  ChatService({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  /// Generates a stable, order-independent ID for any 1:1 conversation.
  static String buildDirectChatId(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return 'direct_${ids[0]}_${ids[1]}';
  }

  static const int maxNicknameLength = 40;
  static const int maxGroupNameLength = 48;
  static const int maxGroupPhotoBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxImageAttachmentBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxVoiceAttachmentBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxFileAttachmentBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxVoiceDurationMs = 5 * 60 * 1000; // 5 minutes
  static const int maxWaveformSamples = 48;

  /// Uploads a group photo to Cloudinary and updates `groupPhotoUrl` on
  /// `chats/{chatId}`.
  Future<String> uploadAndSetGroupPhoto({
    required String chatId,
    required Uint8List bytes,
    String extension = 'jpg',
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to update the group photo.');
    }
    if (bytes.isEmpty) {
      throw const ChatFailure('Selected image is empty.');
    }
    if (bytes.length > maxGroupPhotoBytes) {
      throw const ChatFailure('Group image must be 5 MB or smaller.');
    }

    try {
      final result = await CloudinaryService().uploadImage(
        bytes: bytes,
        uploadPreset: CloudinaryConfig.avatarUploadPreset,
        filename:
            'group_${chatId}_${DateTime.now().millisecondsSinceEpoch}.$extension',
        folder: 'convo/groups/$chatId',
      );

      await _chats.doc(chatId).update({
        'groupPhotoUrl': result.secureUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return result.secureUrl;
    } on CloudinaryFailure catch (e) {
      throw ChatFailure(e.message);
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Removes the group photo by clearing `groupPhotoUrl` on `chats/{chatId}`.
  Future<void> removeGroupPhoto(String chatId) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to remove the group photo.');
    }

    try {
      await _chats.doc(chatId).update({
        'groupPhotoUrl': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Renames a group chat on `chats/{chatId}`.
  Future<void> updateGroupName({
    required String chatId,
    required String groupName,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to rename this group.');
    }

    final trimmed = groupName.trim();
    if (trimmed.isEmpty || trimmed.length > maxGroupNameLength) {
      throw const ChatFailure(
        'Group name must be between 1 and $maxGroupNameLength characters.',
      );
    }

    try {
      await _chats.doc(chatId).update({
        'groupName': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Adds one or more users to a group chat's `participantIds`,
  /// `participantInfo`, and `unreadCounts`.
  Future<void> addGroupMembers({
    required String chatId,
    required List<UserProfile> newMembers,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to add members.');
    }
    if (newMembers.isEmpty) return;

    final chatRef = _chats.doc(chatId);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(chatRef);
        if (!snap.exists) {
          throw const ChatFailure('Group chat not found.');
        }
        final data = snap.data() ?? const <String, dynamic>{};
        final participants =
            (data['participantIds'] is List
                    ? (data['participantIds'] as List).whereType<String>()
                    : const <String>[])
                .toSet();
        final info = Map<String, dynamic>.from(
          data['participantInfo'] is Map
              ? data['participantInfo'] as Map
              : const <String, dynamic>{},
        );
        final unread = Map<String, dynamic>.from(
          data['unreadCounts'] is Map
              ? data['unreadCounts'] as Map
              : const <String, dynamic>{},
        );

        var added = 0;
        for (final user in newMembers) {
          if (user.uid.isEmpty || participants.contains(user.uid)) continue;
          participants.add(user.uid);
          info[user.uid] = {
            'displayName': user.displayName,
            'username': user.username,
            'photoUrl': user.photoUrl,
          };
          unread[user.uid] = 0;
          added++;
        }
        if (added == 0) return;

        final sortedIds = participants.toList()..sort();
        tx.update(chatRef, {
          'participantIds': sortedIds,
          'participantInfo': info,
          'unreadCounts': unread,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Removes a member from a group chat (used by admins or when leaving).
  Future<void> removeGroupMember({
    required String chatId,
    required String memberUid,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to update group members.');
    }

    final chatRef = _chats.doc(chatId);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(chatRef);
        if (!snap.exists) {
          throw const ChatFailure('Group chat not found.');
        }
        final data = snap.data() ?? const <String, dynamic>{};
        final participants =
            (data['participantIds'] is List
                    ? (data['participantIds'] as List).whereType<String>()
                    : const <String>[])
                .where((id) => id != memberUid)
                .toList();
        final admins =
            (data['adminIds'] is List
                    ? (data['adminIds'] as List).whereType<String>()
                    : const <String>[])
                .where((id) => id != memberUid)
                .toList();
        final info = Map<String, dynamic>.from(
          data['participantInfo'] is Map
              ? data['participantInfo'] as Map
              : const <String, dynamic>{},
        )..remove(memberUid);
        final unread = Map<String, dynamic>.from(
          data['unreadCounts'] is Map
              ? data['unreadCounts'] as Map
              : const <String, dynamic>{},
        )..remove(memberUid);

        // Promote the first remaining member if the last admin left.
        if (admins.isEmpty && participants.isNotEmpty) {
          admins.add(participants.first);
        }

        tx.update(chatRef, {
          'participantIds': participants,
          'adminIds': admins,
          'participantInfo': info,
          'unreadCounts': unread,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Grants or revokes admin status for [memberUid] in a group chat.
  Future<void> toggleGroupAdmin({
    required String chatId,
    required String memberUid,
    required bool makeAdmin,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to manage admins.');
    }

    try {
      await _chats.doc(chatId).update({
        'adminIds': makeAdmin
            ? FieldValue.arrayUnion([memberUid])
            : FieldValue.arrayRemove([memberUid]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Removes the signed-in user from the group chat.
  Future<void> leaveGroupChat(String chatId) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to leave this group.');
    }
    await removeGroupMember(chatId: chatId, memberUid: currentUid);
  }

  /// Saves the shared conversation theme ID on `chats/{chatId}`.
  Future<void> setChatTheme({
    required String chatId,
    required String themeId,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to change the chat theme.');
    }

    final resolved = ChatThemeOption.fromId(themeId);
    try {
      await _chats.doc(chatId).update({'themeId': resolved.id});
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Sets or clears (when empty) a participant's shared nickname in `chats/{chatId}`.
  Future<void> setChatNickname({
    required String chatId,
    required String targetUid,
    required String nickname,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to update nicknames.');
    }

    final cleanUid = targetUid.trim();
    if (cleanUid.isEmpty) {
      throw const ChatFailure('Invalid participant.');
    }

    final trimmed = nickname.trim();
    if (trimmed.length > maxNicknameLength) {
      throw const ChatFailure(
        'Nicknames must be $maxNicknameLength characters or fewer.',
      );
    }

    try {
      await _chats.doc(chatId).update({
        'nicknames.$cleanUid': trimmed.isEmpty ? FieldValue.delete() : trimmed,
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Creates a new group chat document in `chats` and returns its `chatId`.
  Future<String> createGroupChat({
    required List<UserProfile> members,
    String groupName = '',
    String groupPhotoUrl = '',
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const ChatFailure('Please sign in to create a group chat.');
    }

    final uniqueMembers = <String, UserProfile>{};
    for (final member in members) {
      if (member.uid.isNotEmpty && member.uid != currentUser.uid) {
        uniqueMembers[member.uid] = member;
      }
    }

    if (uniqueMembers.length < 2) {
      throw const ChatFailure(
        'Select at least 2 people to create a group chat.',
      );
    }

    final mySummary = await _fetchMySummary(currentUser);
    final participantIds = <String>[currentUser.uid, ...uniqueMembers.keys]
      ..sort();
    final participantInfo = <String, Map<String, dynamic>>{
      currentUser.uid: mySummary,
      for (final entry in uniqueMembers.entries)
        entry.key: {
          'displayName': entry.value.displayName,
          'username': entry.value.username,
          'photoUrl': entry.value.photoUrl,
        },
    };
    final unreadCounts = <String, int>{
      for (final uid in participantIds) uid: 0,
    };

    final cleanName = groupName.trim();
    final resolvedName = cleanName.isNotEmpty
        ? cleanName
        : uniqueMembers.values
              .take(3)
              .map((u) => u.displayName.split(RegExp(r'\s+')).first)
              .join(', ');

    final chatRef = _chats.doc();
    try {
      await chatRef.set({
        'type': 'group',
        'groupName': resolvedName,
        'groupPhotoUrl': groupPhotoUrl.trim(),
        'adminIds': [currentUser.uid],
        'participantIds': participantIds,
        'participantInfo': participantInfo,
        'unreadCounts': unreadCounts,
        'requestStatus': ChatRequestStatus.accepted.value,
        'themeId': ChatThemeOption.defaultId,
        'nicknames': <String, String>{},
        'initiatedBy': currentUser.uid,
        'respondedBy': '',
        'respondedAt': null,
        'lastMessageText': '',
        'lastMessageSenderId': '',
        'lastMessageAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return chatRef.id;
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Fetches the existing 1:1 chat document between the signed-in user and
  /// [peer], or creates it in the `none` state until the first message is sent.
  Future<String> getOrCreateDirectChat(UserProfile peer) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const ChatFailure('Please sign in to start a conversation.');
    }
    if (currentUser.uid == peer.uid) {
      throw const ChatFailure('You cannot start a chat with yourself.');
    }

    final chatId = buildDirectChatId(currentUser.uid, peer.uid);
    final chatRef = _chats.doc(chatId);

    try {
      final existing = await chatRef.get();
      if (existing.exists) return chatId;

      final mySnapshot = await _fetchMySummary(currentUser);
      final participantIds = [currentUser.uid, peer.uid]..sort();

      await chatRef.set({
        'type': 'direct',
        'participantIds': participantIds,
        'participantInfo': {
          currentUser.uid: mySnapshot,
          peer.uid: {
            'displayName': peer.displayName,
            'username': peer.username,
            'photoUrl': peer.photoUrl,
          },
        },
        'unreadCounts': {currentUser.uid: 0, peer.uid: 0},
        'requestStatus': ChatRequestStatus.none.value,
        'themeId': ChatThemeOption.defaultId,
        'nicknames': <String, String>{},
        'initiatedBy': '',
        'respondedBy': '',
        'respondedAt': null,
        'lastMessageText': '',
        'lastMessageSenderId': '',
        'lastMessageAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return chatId;
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Streams chat metadata (including message-request state) live.
  Stream<ChatThread?> streamChatThread(String chatId) {
    return _chats.doc(chatId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ChatThread.fromFirestore(doc);
    });
  }

  /// Streams all visible conversations for the signed-in user, newest first.
  /// Sorts in Dart so no composite Firestore index is required.
  Stream<List<ChatThread>> streamUserChats() {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      return Stream.value(const <ChatThread>[]);
    }

    return _chats
        .where('participantIds', arrayContains: currentUid)
        .snapshots()
        .map((snap) {
          final threads = snap.docs
              .map(ChatThread.fromFirestore)
              .where(
                (thread) =>
                    thread.lastMessageText.isNotEmpty ||
                    thread.requestStatus == ChatRequestStatus.accepted,
              )
              .toList();

          threads.sort((a, b) {
            final aTime = _sortTimestamp(a);
            final bTime = _sortTimestamp(b);
            return bTime.compareTo(aTime);
          });

          return threads;
        });
  }

  /// Streams the signed-in user's blocked UIDs for live inbox filtering.
  Stream<Set<String>> streamBlockedUids() {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      return Stream.value(const <String>{});
    }

    return _users
        .doc(currentUid)
        .collection('blockedUsers')
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.id).toSet());
  }

  CollectionReference<Map<String, dynamic>> _chatPrefs(String uid) =>
      _users.doc(uid).collection('chatPreferences');

  /// Streams the current user's private pin/mute/unread/hide settings per chat.
  Stream<Map<String, ChatPreference>> streamChatPreferences() {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      return Stream.value(const <String, ChatPreference>{});
    }

    return _chatPrefs(currentUid).snapshots().map((snap) {
      final prefs = <String, ChatPreference>{};
      for (final doc in snap.docs) {
        prefs[doc.id] = ChatPreference.fromFirestore(doc);
      }
      return prefs;
    });
  }

  /// Streams the signed-in user's private preference doc for a single chat so
  /// `ChatRoomScreen` can hide messages sent before `hiddenAt`.
  Stream<ChatPreference> streamChatPreference(String chatId) {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      return Stream.value(ChatPreference.empty);
    }

    return _chatPrefs(currentUid).doc(chatId).snapshots().map((doc) {
      if (!doc.exists) return ChatPreference.empty;
      return ChatPreference.fromFirestore(doc);
    });
  }

  Future<void> setChatPinned({
    required String chatId,
    required bool isPinned,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to pin conversations.');
    }

    try {
      await _chatPrefs(currentUid).doc(chatId).set({
        'isPinned': isPinned,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  Future<void> setChatMuted({
    required String chatId,
    required bool isMuted,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to mute conversations.');
    }

    try {
      await _chatPrefs(currentUid).doc(chatId).set({
        'isMuted': isMuted,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  Future<void> setChatMarkedUnread({
    required String chatId,
    required bool isMarkedUnread,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to update this conversation.');
    }

    try {
      if (isMarkedUnread) {
        await _chatPrefs(currentUid).doc(chatId).set({
          'isMarkedUnread': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        await markChatRead(chatId);
      }
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Hides [chatId] for the signed-in user only. The chat automatically
  /// reappears if a newer message arrives later.
  Future<void> hideChatForMe(String chatId) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to delete conversations.');
    }

    try {
      await _chatPrefs(currentUid).doc(chatId).set({
        'hiddenAt': FieldValue.serverTimestamp(),
        'isPinned': false,
        'isMarkedUnread': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }

    try {
      await _chats.doc(chatId).update({'unreadCounts.$currentUid': 0});
    } catch (e) {
      debugPrint('Unread reset on hideChatForMe skipped: $e');
    }
  }

  /// Fetches a peer's full [UserProfile] when opening a chat row whose live
  /// stream hasn't emitted yet.
  Future<UserProfile?> fetchUserProfile(String uid) async {
    try {
      final doc = await _users.doc(uid).get();
      if (!doc.exists) return null;
      return UserProfile.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  DateTime _sortTimestamp(ChatThread thread) {
    final resolved = thread.lastMessageAt ?? thread.updatedAt;
    if (resolved != null) return resolved;
    // Keep a freshly sent optimistic message pinned at the top until the
    // server timestamp resolves.
    if (thread.lastMessageText.isNotEmpty) return DateTime.now();
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// Streams whether the signed-in user currently blocks [peerUid].
  Stream<bool> streamIsPeerBlocked(String peerUid) {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) return Stream.value(false);

    return _users
        .doc(currentUid)
        .collection('blockedUsers')
        .doc(peerUid)
        .snapshots()
        .map((doc) => doc.exists);
  }

  /// Streams messages newest-first for `ListView(reverse: true)`.
  Stream<List<ChatMessage>> streamMessages(String chatId, {int limit = 60}) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(ChatMessage.fromFirestore).toList());
  }

  /// Atomically appends a text message to a group chat and increments unread
  /// counts for all other members in the group.
  /// Atomically appends a text or link message to a group chat.
  Future<void> sendGroupTextMessage({
    required String chatId,
    required String text,
    MessageLinkPreview? linkPreview,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to send messages.');
    }

    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final resolved = _resolveTextOrLink(trimmed, linkPreview);
    await _commitGroupMessage(
      chatId: chatId,
      currentUid: currentUid,
      type: resolved.type,
      text: trimmed,
      linkPreview: resolved.linkPreview,
    );
  }

  /// Atomically appends a text or link message to a direct chat.
  Future<void> sendTextMessage({
    required String chatId,
    required String peerUid,
    required String text,
    MessageLinkPreview? linkPreview,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to send messages.');
    }

    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final resolved = _resolveTextOrLink(trimmed, linkPreview);
    await _commitDirectMessage(
      chatId: chatId,
      peerUid: peerUid,
      currentUid: currentUid,
      type: resolved.type,
      text: trimmed,
      linkPreview: resolved.linkPreview,
    );
  }

  /// Uploads an image to Cloudinary and sends it to a direct or group chat.
  Future<void> sendImageMessage({
    required String chatId,
    required bool isGroup,
    required Uint8List bytes,
    String? peerUid,
    String caption = '',
    String extension = 'jpg',
    String mimeType = 'image/jpeg',
    int? width,
    int? height,
    String? uploadPreset,
  }) async {
    final currentUid = _requireSendContext(isGroup: isGroup, peerUid: peerUid);
    if (bytes.isEmpty) throw const ChatFailure('Selected image is empty.');
    if (bytes.length > maxImageAttachmentBytes) {
      throw const ChatFailure('Images must be 10 MB or smaller.');
    }

    await _preFlightCanSend(
      chatId: chatId,
      currentUid: currentUid,
      isGroup: isGroup,
    );

    final safeExt = extension.replaceAll('.', '').trim().toLowerCase();
    final filename =
        'img_${DateTime.now().millisecondsSinceEpoch}.${safeExt.isEmpty ? 'jpg' : safeExt}';

    try {
      final result = await CloudinaryService().uploadImage(
        bytes: bytes,
        uploadPreset: uploadPreset ?? CloudinaryConfig.avatarUploadPreset,
        filename: filename,
        folder: 'convo/chats/$chatId/images',
      );

      final attachment = MessageAttachment(
        url: result.secureUrl,
        publicId: result.publicId,
        fileName: filename,
        mimeType: mimeType,
        sizeBytes: result.sizeBytes ?? bytes.length,
        width: result.width ?? width,
        height: result.height ?? height,
      );

      await _commitByTarget(
        chatId: chatId,
        currentUid: currentUid,
        isGroup: isGroup,
        peerUid: peerUid,
        type: ChatMessageType.image,
        text: caption.trim(),
        attachment: attachment,
      );
    } on CloudinaryFailure catch (e) {
      throw ChatFailure(e.message);
    }
  }

  /// Uploads a recorded voice note to Cloudinary (`video` resource type) and
  /// sends it to a direct or group chat.
  Future<void> sendVoiceMessage({
    required String chatId,
    required bool isGroup,
    required Uint8List bytes,
    required int durationMs,
    String? peerUid,
    String extension = 'm4a',
    String mimeType = 'audio/mp4',
    List<double> waveform = const <double>[],
    String? uploadPreset,
  }) async {
    final currentUid = _requireSendContext(isGroup: isGroup, peerUid: peerUid);
    if (bytes.isEmpty) throw const ChatFailure('Voice recording is empty.');
    if (bytes.length > maxVoiceAttachmentBytes) {
      throw const ChatFailure('Voice messages must be 10 MB or smaller.');
    }
    if (durationMs > maxVoiceDurationMs) {
      throw const ChatFailure('Voice messages must be 5 minutes or shorter.');
    }

    await _preFlightCanSend(
      chatId: chatId,
      currentUid: currentUid,
      isGroup: isGroup,
    );

    final safeExt = extension.replaceAll('.', '').trim().toLowerCase();
    final filename =
        'voice_${DateTime.now().millisecondsSinceEpoch}.${safeExt.isEmpty ? 'm4a' : safeExt}';

    try {
      final result = await CloudinaryService().uploadAudio(
        bytes: bytes,
        uploadPreset: uploadPreset ?? CloudinaryConfig.avatarUploadPreset,
        filename: filename,
        folder: 'convo/chats/$chatId/voice',
      );

      final attachment = MessageAttachment(
        url: result.secureUrl,
        publicId: result.publicId,
        fileName: filename,
        mimeType: mimeType,
        sizeBytes: result.sizeBytes ?? bytes.length,
        durationMs: result.durationMs ?? durationMs,
        waveform: _normalizeWaveform(waveform),
      );

      await _commitByTarget(
        chatId: chatId,
        currentUid: currentUid,
        isGroup: isGroup,
        peerUid: peerUid,
        type: ChatMessageType.voice,
        text: '',
        attachment: attachment,
      );
    } on CloudinaryFailure catch (e) {
      throw ChatFailure(e.message);
    }
  }

  /// Uploads a document/file to Cloudinary (`raw` resource type) and sends it
  /// to a direct or group chat.
  Future<void> sendFileMessage({
    required String chatId,
    required bool isGroup,
    required Uint8List bytes,
    required String fileName,
    String? peerUid,
    String caption = '',
    String mimeType = 'application/octet-stream',
    String? uploadPreset,
  }) async {
    final currentUid = _requireSendContext(isGroup: isGroup, peerUid: peerUid);
    if (bytes.isEmpty) throw const ChatFailure('Selected file is empty.');
    if (bytes.length > maxFileAttachmentBytes) {
      throw const ChatFailure('Files must be 10 MB or smaller.');
    }

    await _preFlightCanSend(
      chatId: chatId,
      currentUid: currentUid,
      isGroup: isGroup,
    );

    final cleanName = fileName.trim().isEmpty
        ? 'file_${DateTime.now().millisecondsSinceEpoch}'
        : fileName.trim();

    try {
      final result = await CloudinaryService().uploadRawFile(
        bytes: bytes,
        uploadPreset: uploadPreset ?? CloudinaryConfig.avatarUploadPreset,
        filename: cleanName,
        folder: 'convo/chats/$chatId/files',
      );

      final attachment = MessageAttachment(
        url: result.secureUrl,
        publicId: result.publicId,
        fileName: cleanName,
        mimeType: mimeType,
        sizeBytes: result.sizeBytes ?? bytes.length,
      );

      await _commitByTarget(
        chatId: chatId,
        currentUid: currentUid,
        isGroup: isGroup,
        peerUid: peerUid,
        type: ChatMessageType.file,
        text: caption.trim(),
        attachment: attachment,
      );
    } on CloudinaryFailure catch (e) {
      throw ChatFailure(e.message);
    }
  }

  // --- Shared private helpers for message sending ---

  String _requireSendContext({required bool isGroup, String? peerUid}) {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to send messages.');
    }
    if (!isGroup && (peerUid == null || peerUid.trim().isEmpty)) {
      throw const ChatFailure('Invalid recipient.');
    }
    return currentUid;
  }

  ({ChatMessageType type, MessageLinkPreview? linkPreview}) _resolveTextOrLink(
    String trimmed,
    MessageLinkPreview? providedPreview,
  ) {
    if (providedPreview != null && providedPreview.url.trim().isNotEmpty) {
      return (type: ChatMessageType.link, linkPreview: providedPreview);
    }

    final firstUrl = UrlUtils.extractFirstUrl(trimmed);
    if (firstUrl != null) {
      return (
        type: ChatMessageType.link,
        linkPreview: MessageLinkPreview(
          url: firstUrl,
          domain: UrlUtils.displayDomain(firstUrl),
        ),
      );
    }

    return (type: ChatMessageType.text, linkPreview: null);
  }

  Future<void> _preFlightCanSend({
    required String chatId,
    required String currentUid,
    required bool isGroup,
  }) async {
    try {
      final snap = await _chats.doc(chatId).get();
      if (!snap.exists) {
        throw ChatFailure(
          isGroup ? 'Group chat not found.' : 'Conversation not found.',
        );
      }
      final data = snap.data() ?? const <String, dynamic>{};

      if (isGroup) {
        final rawParticipants = data['participantIds'];
        final participants = rawParticipants is List
            ? rawParticipants.whereType<String>()
            : const <String>[];
        if (!participants.contains(currentUid)) {
          throw const ChatFailure('You are no longer a member of this group.');
        }
        return;
      }

      final lastText = (data['lastMessageText'] as String?) ?? '';
      final status = ChatRequestStatus.fromValue(
        data['requestStatus'] as String?,
        hasMessages: lastText.isNotEmpty,
      );
      final initiatedBy = (data['initiatedBy'] as String?) ?? '';

      if (status == ChatRequestStatus.declined) {
        throw const ChatFailure(
          'This conversation is no longer accepting messages.',
        );
      }
      if (status == ChatRequestStatus.pending && initiatedBy != currentUid) {
        throw const ChatFailure('Accept this message request before replying.');
      }
    } on ChatFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  Future<void> _commitByTarget({
    required String chatId,
    required String currentUid,
    required bool isGroup,
    required String? peerUid,
    required ChatMessageType type,
    required String text,
    MessageAttachment? attachment,
    MessageLinkPreview? linkPreview,
  }) {
    if (isGroup) {
      return _commitGroupMessage(
        chatId: chatId,
        currentUid: currentUid,
        type: type,
        text: text,
        attachment: attachment,
        linkPreview: linkPreview,
      );
    }
    return _commitDirectMessage(
      chatId: chatId,
      peerUid: peerUid!,
      currentUid: currentUid,
      type: type,
      text: text,
      attachment: attachment,
      linkPreview: linkPreview,
    );
  }

  Map<String, dynamic> _buildMessagePayload({
    required String senderId,
    required ChatMessageType type,
    required String text,
    MessageAttachment? attachment,
    MessageLinkPreview? linkPreview,
  }) {
    return <String, dynamic>{
      'senderId': senderId,
      'type': type.value,
      'text': text,
      if (attachment != null) 'attachment': attachment.toMap(),
      if (linkPreview != null) 'linkPreview': linkPreview.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> _commitGroupMessage({
    required String chatId,
    required String currentUid,
    required ChatMessageType type,
    required String text,
    MessageAttachment? attachment,
    MessageLinkPreview? linkPreview,
  }) async {
    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();
    final preview = ChatMessage.buildPreviewLabel(
      type: type,
      text: text,
      attachment: attachment,
      linkPreview: linkPreview,
    );

    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(chatRef);
        if (!snap.exists) {
          throw const ChatFailure('Group chat not found.');
        }

        final data = snap.data() ?? const <String, dynamic>{};
        final rawParticipants = data['participantIds'];
        final participants = rawParticipants is List
            ? rawParticipants.whereType<String>().toList()
            : const <String>[];

        if (!participants.contains(currentUid)) {
          throw const ChatFailure('You are no longer a member of this group.');
        }

        final rawUnread = data['unreadCounts'];
        final unreadCounts = <String, int>{};
        for (final uid in participants) {
          if (uid == currentUid) {
            unreadCounts[uid] = 0;
          } else {
            final currentCount = rawUnread is Map && rawUnread[uid] is num
                ? (rawUnread[uid] as num).toInt()
                : 0;
            unreadCounts[uid] = currentCount + 1;
          }
        }

        tx.set(
          messageRef,
          _buildMessagePayload(
            senderId: currentUid,
            type: type,
            text: text,
            attachment: attachment,
            linkPreview: linkPreview,
          ),
        );

        tx.update(chatRef, {
          'lastMessageText': preview,
          'lastMessageType': type.value,
          'lastMessageSenderId': currentUid,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'unreadCounts': unreadCounts,
        });
      });
    } on ChatFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  Future<void> _commitDirectMessage({
    required String chatId,
    required String peerUid,
    required String currentUid,
    required ChatMessageType type,
    required String text,
    MessageAttachment? attachment,
    MessageLinkPreview? linkPreview,
  }) async {
    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();
    final preview = ChatMessage.buildPreviewLabel(
      type: type,
      text: text,
      attachment: attachment,
      linkPreview: linkPreview,
    );

    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(chatRef);
        if (!snap.exists) {
          throw const ChatFailure('Conversation not found.');
        }

        final data = snap.data() ?? const <String, dynamic>{};
        final lastText = (data['lastMessageText'] as String?) ?? '';
        final status = ChatRequestStatus.fromValue(
          data['requestStatus'] as String?,
          hasMessages: lastText.isNotEmpty,
        );
        final initiatedBy = (data['initiatedBy'] as String?) ?? '';

        if (status == ChatRequestStatus.declined) {
          throw const ChatFailure(
            'This conversation is no longer accepting messages.',
          );
        }
        if (status == ChatRequestStatus.pending && initiatedBy != currentUid) {
          throw const ChatFailure(
            'Accept this message request before replying.',
          );
        }

        tx.set(
          messageRef,
          _buildMessagePayload(
            senderId: currentUid,
            type: type,
            text: text,
            attachment: attachment,
            linkPreview: linkPreview,
          ),
        );

        final updates = <String, Object?>{
          'lastMessageText': preview,
          'lastMessageType': type.value,
          'lastMessageSenderId': currentUid,
          'lastMessageAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'unreadCounts.$currentUid': 0,
          'unreadCounts.$peerUid': FieldValue.increment(1),
        };

        if (status == ChatRequestStatus.none) {
          updates['requestStatus'] = ChatRequestStatus.pending.value;
          updates['initiatedBy'] = currentUid;
        }

        tx.update(chatRef, updates);
      });
    } on ChatFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  List<double> _normalizeWaveform(List<double> samples) {
    if (samples.isEmpty) return const <double>[];
    final clamped = samples
        .map((v) => double.parse(v.clamp(0.05, 1.0).toStringAsFixed(2)))
        .toList();
    if (clamped.length <= maxWaveformSamples) return clamped;

    final step = clamped.length / maxWaveformSamples;
    return List<double>.generate(maxWaveformSamples, (i) {
      final start = (i * step).floor();
      final end = ((i + 1) * step).floor().clamp(start + 1, clamped.length);
      var peak = 0.0;
      for (var j = start; j < end; j++) {
        if (clamped[j] > peak) peak = clamped[j];
      }
      return double.parse(peak.toStringAsFixed(2));
    });
  }

  /// Accepts a pending (or previously self-declined) message request.
  Future<void> acceptMessageRequest(String chatId) async {
    await _updateRequestStatus(chatId, ChatRequestStatus.accepted);
  }

  /// Declines a pending message request without adding or blocking the sender.
  Future<void> declineMessageRequest(String chatId) async {
    await _updateRequestStatus(chatId, ChatRequestStatus.declined);
  }

  /// Declines the request (if still pending) and blocks [peer] in `blockedUsers`.
  Future<void> blockAndDeclineRequest({
    required String chatId,
    required UserProfile peer,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to block users.');
    }

    final chatRef = _chats.doc(chatId);
    final blockedRef = _users
        .doc(currentUid)
        .collection('blockedUsers')
        .doc(peer.uid);

    try {
      final snap = await chatRef.get();
      final data = snap.data() ?? const <String, dynamic>{};
      final status = ChatRequestStatus.fromValue(
        data['requestStatus'] as String?,
        hasMessages: ((data['lastMessageText'] as String?) ?? '').isNotEmpty,
      );
      final initiatedBy = (data['initiatedBy'] as String?) ?? '';

      final batch = _db.batch();
      if (snap.exists &&
          status == ChatRequestStatus.pending &&
          initiatedBy != currentUid) {
        batch.update(chatRef, {
          'requestStatus': ChatRequestStatus.declined.value,
          'respondedBy': currentUid,
          'respondedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'unreadCounts.$currentUid': 0,
        });
      }

      batch.set(blockedRef, {
        'uid': peer.uid,
        'displayName': peer.displayName,
        'username': peer.username,
        'photoUrl': peer.photoUrl,
        'blockedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  Future<void> _updateRequestStatus(
    String chatId,
    ChatRequestStatus status,
  ) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to respond to this request.');
    }

    try {
      await _chats.doc(chatId).update({
        'requestStatus': status.value,
        'respondedBy': currentUid,
        'respondedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'unreadCounts.$currentUid': 0,
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Toggles the signed-in user's emoji reaction on a message.
  ///
  /// When reacting to someone else's message, writes (or updates) a reaction
  /// notification under `users/{senderId}/notifications`. Removing the reaction
  /// removes that notification doc cleanly.
  Future<void> toggleMessageReaction({
    required String chatId,
    required ChatMessage message,
    required String emoji,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw const ChatFailure('Please sign in to react to messages.');
    }

    final currentUid = currentUser.uid;
    final cleanEmoji = emoji.trim();
    if (cleanEmoji.isEmpty) return;

    final existing = message.reactionFor(currentUid);
    final isRemoving = existing == cleanEmoji;

    final messageRef = _chats
        .doc(chatId)
        .collection('messages')
        .doc(message.id);

    try {
      await messageRef.update({
        'reactions.$currentUid': isRemoving ? FieldValue.delete() : cleanEmoji,
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }

    // Write/update/remove a notification reminder for the message author.
    final authorUid = message.senderId.trim();
    if (authorUid.isEmpty || authorUid == currentUid) return;

    final notifId = 'msg_react_${chatId}_${message.id}_$currentUid';
    final notifRef = _users
        .doc(authorUid)
        .collection('notifications')
        .doc(notifId);

    try {
      if (isRemoving) {
        await notifRef.delete();
        return;
      }

      final mySummary = await _fetchMySummary(currentUser);
      final label = message.previewLabel.trim();
      final preview = label.isNotEmpty
          ? '"${label.length > 90 ? '${label.substring(0, 90)}…' : label}"'
          : null;

      await notifRef.set({
        'type': 'reaction',
        'actorUid': currentUid,
        'actorName': mySummary['displayName'],
        'actorPhotoUrl': mySummary['photoUrl'],
        'actionText': 'reacted $cleanEmoji to your',
        'targetName': 'Message',
        'previewText': ?preview,
        'reactionEmoji': cleanEmoji,
        'chatId': chatId,
        'messageId': message.id,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Do not fail the reaction toggle if notification write is restricted.
      debugPrint('Reaction notification skipped: $e');
    }
  }

  /// Hides [messageId] only for the signed-in user without removing it for
  /// other participants.
  Future<void> deleteMessageForMe({
    required String chatId,
    required String messageId,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to delete messages.');
    }

    try {
      await _chats
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
            'deletedFor': FieldValue.arrayUnion([currentUid]),
          });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Deletes the sender's message for everyone in the conversation and replaces
  /// its content with a deleted placeholder.
  Future<void> deleteMessageForEveryone({
    required String chatId,
    required ChatMessage message,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to delete messages.');
    }
    if (message.senderId != currentUid) {
      throw const ChatFailure('You can only delete your own messages for everyone.');
    }

    try {
      final chatRef = _chats.doc(chatId);
      final msgRef = chatRef.collection('messages').doc(message.id);

      await msgRef.update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'text': '',
        'type': 'text',
        'attachment': null,
        'linkPreview': null,
      });

      final chatSnap = await chatRef.get();
      if (chatSnap.exists) {
        final data = chatSnap.data() ?? const <String, dynamic>{};
        final updates = <String, dynamic>{};
        if ((data['pinnedMessageId'] as String?) == message.id) {
          updates['pinnedMessageId'] = null;
          updates['pinnedMessageText'] = '';
          updates['pinnedMessageSenderId'] = '';
          updates['pinnedBy'] = '';
          updates['pinnedAt'] = null;
        }
        final latestSnap = await chatRef
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .limit(1)
            .get();
        if (latestSnap.docs.isNotEmpty &&
            latestSnap.docs.first.id == message.id) {
          updates['lastMessageText'] = 'Message deleted';
          updates['lastMessageType'] = 'text';
        }
        if (updates.isNotEmpty) {
          updates['updatedAt'] = FieldValue.serverTimestamp();
          await chatRef.update(updates);
        }
      }
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Pins [message] to the top of the conversation for all participants.
  Future<void> pinMessage({
    required String chatId,
    required ChatMessage message,
  }) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to pin messages.');
    }
    if (message.isDeleted) {
      throw const ChatFailure('Cannot pin a deleted message.');
    }

    try {
      final preview = message.previewLabel.trim();
      final truncated = preview.length > 200
          ? '${preview.substring(0, 197)}...'
          : preview;
      await _chats.doc(chatId).update({
        'pinnedMessageId': message.id,
        'pinnedMessageText': truncated.isNotEmpty ? truncated : 'Pinned message',
        'pinnedMessageSenderId': message.senderId,
        'pinnedBy': currentUid,
        'pinnedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Removes the pinned message banner from [chatId].
  Future<void> unpinMessage(String chatId) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) {
      throw const ChatFailure('Please sign in to unpin messages.');
    }

    try {
      await _chats.doc(chatId).update({
        'pinnedMessageId': null,
        'pinnedMessageText': '',
        'pinnedMessageSenderId': '',
        'pinnedBy': '',
        'pinnedAt': null,
      });
    } on FirebaseException catch (e) {
      throw ChatFailure(_mapFirebaseError(e));
    }
  }

  /// Resets the current user's unread count (and manual unread flag) for [chatId].
  Future<void> markChatRead(String chatId) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid == null) return;

    try {
      await _chats.doc(chatId).update({'unreadCounts.$currentUid': 0});
    } catch (e) {
      debugPrint('markChatRead skipped: $e');
    }

    try {
      await _chatPrefs(currentUid)
          .doc(chatId)
          .update({'isMarkedUnread': false});
    } catch (_) {
      // No preference doc exists yet for this chat — safe to ignore.
    }
  }

  Future<Map<String, dynamic>> _fetchMySummary(User currentUser) async {
    Map<String, dynamic>? data;
    try {
      final doc = await _users.doc(currentUser.uid).get();
      data = doc.data();
    } catch (e) {
      debugPrint('Current user profile lookup skipped: $e');
    }

    final docName = (data?['displayName'] as String?)?.trim() ?? '';
    final docUsername = (data?['username'] as String?)?.trim() ?? '';
    final docPhoto = (data?['photoUrl'] as String?)?.trim() ?? '';

    final authName = currentUser.displayName?.trim() ?? '';
    final emailPrefix = currentUser.email?.split('@').first.trim() ?? '';

    return {
      'displayName': docName.isNotEmpty
          ? docName
          : (authName.isNotEmpty
                ? authName
                : (emailPrefix.isNotEmpty ? emailPrefix : 'Convo User')),
      'username': docUsername,
      'photoUrl': docPhoto.isNotEmpty
          ? docPhoto
          : (currentUser.photoURL?.trim() ?? ''),
    };
  }

  String _mapFirebaseError(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' =>
        'Permission denied. Check your Firestore rules for chats and messages.',
      'unavailable' ||
      'network-request-failed' => 'Network error. Check your connection.',
      _ => e.message ?? 'Could not update conversation.',
    };
  }
}
