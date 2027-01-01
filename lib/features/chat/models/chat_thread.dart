import 'package:cloud_firestore/cloud_firestore.dart';

import 'chat_theme_option.dart';
import 'message_attachment.dart';

enum ChatRequestStatus {
  none,
  pending,
  accepted,
  declined;

  String get value => name;

  static ChatRequestStatus fromValue(String? raw, {required bool hasMessages}) {
    return switch (raw) {
      'none' => ChatRequestStatus.none,
      'pending' => ChatRequestStatus.pending,
      'accepted' => ChatRequestStatus.accepted,
      'declined' => ChatRequestStatus.declined,
      _ => hasMessages ? ChatRequestStatus.accepted : ChatRequestStatus.none,
    };
  }
}

class ChatParticipantInfo {
  const ChatParticipantInfo({
    required this.displayName,
    this.username = '',
    this.photoUrl = '',
  });

  final String displayName;
  final String username;
  final String photoUrl;

  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  factory ChatParticipantInfo.fromMap(Map<String, dynamic> map) {
    final rawName = (map['displayName'] as String?)?.trim() ?? '';
    return ChatParticipantInfo(
      displayName: rawName.isNotEmpty ? rawName : 'Convo User',
      username: (map['username'] as String?)?.trim() ?? '',
      photoUrl: (map['photoUrl'] as String?)?.trim() ?? '',
    );
  }
}

class ChatThread {
  const ChatThread({
    required this.chatId,
    required this.type,
    required this.participantIds,
    required this.requestStatus,
    this.groupName = '',
    this.groupPhotoUrl = '',
    this.adminIds = const <String>[],
    this.participantInfo = const <String, ChatParticipantInfo>{},
    this.unreadCounts = const <String, int>{},
    this.nicknames = const <String, String>{},
    this.themeId = ChatThemeOption.defaultId,
    this.initiatedBy = '',
    this.respondedBy = '',
    this.respondedAt,
    this.lastMessageText = '',
    this.lastMessageType = 'text',
    this.lastMessageSenderId = '',
    this.lastMessageAt,
    this.updatedAt,
    this.pinnedMessageId = '',
    this.pinnedMessageText = '',
    this.pinnedMessageSenderId = '',
    this.pinnedBy = '',
    this.pinnedAt,
  });

  final String chatId;
  final String type;
  final List<String> participantIds;
  final ChatRequestStatus requestStatus;
  final String groupName;
  final String groupPhotoUrl;
  final List<String> adminIds;
  final Map<String, ChatParticipantInfo> participantInfo;
  final Map<String, int> unreadCounts;
  final Map<String, String> nicknames;
  final String themeId;
  final String initiatedBy;
  final String respondedBy;
  final DateTime? respondedAt;
  final String lastMessageText;
  final String lastMessageType;
  final String lastMessageSenderId;
  final DateTime? lastMessageAt;
  final DateTime? updatedAt;
  final String pinnedMessageId;
  final String pinnedMessageText;
  final String pinnedMessageSenderId;
  final String pinnedBy;
  final DateTime? pinnedAt;

  bool get hasPinnedMessage => pinnedMessageId.trim().isNotEmpty;

  ChatMessageType get parsedLastMessageType =>
      ChatMessageType.fromValue(lastMessageType);

  bool get isGroup => type == 'group';
  bool get hasGroupPhoto => groupPhotoUrl.trim().isNotEmpty;

  String displayTitle(String currentUid) {
    if (isGroup) {
      if (groupName.trim().isNotEmpty) return groupName.trim();
      final others = participantIds
          .where((id) => id != currentUid)
          .map((id) => participantInfo[id]?.displayName.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
      if (others.isEmpty) return 'Group Chat';
      return others.take(3).join(', ');
    }
    return peerInfo(currentUid)?.displayName ?? 'Convo User';
  }

  ChatThemeOption get theme => ChatThemeOption.fromId(themeId);

  int unreadCountFor(String uid) => unreadCounts[uid] ?? 0;

  String? nicknameFor(String uid) {
    final raw = nicknames[uid]?.trim() ?? '';
    return raw.isNotEmpty ? raw : null;
  }

  String displayNameFor(String uid, {required String fallback}) {
    return nicknameFor(uid) ?? fallback;
  }

  String? otherParticipantUid(String currentUid) {
    if (isGroup) return null;
    for (final uid in participantIds) {
      if (uid != currentUid) return uid;
    }
    return null;
  }

  ChatParticipantInfo? peerInfo(String currentUid) {
    final peerUid = otherParticipantUid(currentUid);
    if (peerUid == null) return null;
    return participantInfo[peerUid];
  }

  bool isIncomingRequest(String currentUid) =>
      requestStatus == ChatRequestStatus.pending &&
      initiatedBy.isNotEmpty &&
      initiatedBy != currentUid;

  bool isOutgoingRequest(String currentUid) =>
      requestStatus == ChatRequestStatus.pending && initiatedBy == currentUid;

  bool isDeclinedBy(String currentUid) =>
      requestStatus == ChatRequestStatus.declined && respondedBy == currentUid;

  bool canSendMessage(String currentUid) =>
      requestStatus == ChatRequestStatus.none ||
      requestStatus == ChatRequestStatus.accepted ||
      isOutgoingRequest(currentUid);

  factory ChatThread.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawParticipants = data['participantIds'];
    final rawAdminIds = data['adminIds'];
    final lastMessageText = (data['lastMessageText'] as String?) ?? '';
    final rawRespondedAt = data['respondedAt'];
    final rawLastMessageAt = data['lastMessageAt'];
    final rawUpdatedAt = data['updatedAt'];
    final rawPinnedAt = data['pinnedAt'];

    final participantInfo = <String, ChatParticipantInfo>{};
    final rawParticipantInfo = data['participantInfo'];
    if (rawParticipantInfo is Map) {
      rawParticipantInfo.forEach((key, value) {
        if (key is String && value is Map) {
          participantInfo[key] = ChatParticipantInfo.fromMap(
            Map<String, dynamic>.from(value),
          );
        }
      });
    }

    final unreadCounts = <String, int>{};
    final rawUnread = data['unreadCounts'];
    if (rawUnread is Map) {
      rawUnread.forEach((key, value) {
        if (key is String && value is num) {
          unreadCounts[key] = value.toInt();
        }
      });
    }

    final nicknames = <String, String>{};
    final rawNicknames = data['nicknames'];
    if (rawNicknames is Map) {
      rawNicknames.forEach((key, value) {
        if (key is String && value is String && value.trim().isNotEmpty) {
          nicknames[key] = value.trim();
        }
      });
    }

    return ChatThread(
      chatId: doc.id,
      type: (data['type'] as String?) ?? 'direct',
      participantIds: rawParticipants is List
          ? rawParticipants.whereType<String>().toList()
          : const <String>[],
      requestStatus: ChatRequestStatus.fromValue(
        data['requestStatus'] as String?,
        hasMessages: lastMessageText.isNotEmpty,
      ),
      groupName: (data['groupName'] as String?)?.trim() ?? '',
      groupPhotoUrl: (data['groupPhotoUrl'] as String?)?.trim() ?? '',
      adminIds: rawAdminIds is List
          ? rawAdminIds.whereType<String>().toList()
          : const <String>[],
      participantInfo: participantInfo,
      unreadCounts: unreadCounts,
      nicknames: nicknames,
      themeId: (data['themeId'] as String?) ?? ChatThemeOption.defaultId,
      initiatedBy: (data['initiatedBy'] as String?) ?? '',
      respondedBy: (data['respondedBy'] as String?) ?? '',
      respondedAt: rawRespondedAt is Timestamp ? rawRespondedAt.toDate() : null,
      lastMessageText: lastMessageText,
      lastMessageType: (data['lastMessageType'] as String?) ?? 'text',
      lastMessageSenderId: (data['lastMessageSenderId'] as String?) ?? '',
      lastMessageAt: rawLastMessageAt is Timestamp
          ? rawLastMessageAt.toDate()
          : null,
      updatedAt: rawUpdatedAt is Timestamp ? rawUpdatedAt.toDate() : null,
      pinnedMessageId: (data['pinnedMessageId'] as String?)?.trim() ?? '',
      pinnedMessageText: (data['pinnedMessageText'] as String?)?.trim() ?? '',
      pinnedMessageSenderId:
          (data['pinnedMessageSenderId'] as String?)?.trim() ?? '',
      pinnedBy: (data['pinnedBy'] as String?)?.trim() ?? '',
      pinnedAt: rawPinnedAt is Timestamp ? rawPinnedAt.toDate() : null,
    );
  }
}