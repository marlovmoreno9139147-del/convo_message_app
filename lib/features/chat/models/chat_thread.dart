import 'package:cloud_firestore/cloud_firestore.dart';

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
      // Keeps older test chat docs usable without requiring a manual reset.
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
    this.participantInfo = const <String, ChatParticipantInfo>{},
    this.unreadCounts = const <String, int>{},
    this.initiatedBy = '',
    this.respondedBy = '',
    this.respondedAt,
    this.lastMessageText = '',
    this.lastMessageSenderId = '',
    this.lastMessageAt,
    this.updatedAt,
  });

  final String chatId;
  final String type;
  final List<String> participantIds;
  final ChatRequestStatus requestStatus;
  final Map<String, ChatParticipantInfo> participantInfo;
  final Map<String, int> unreadCounts;
  final String initiatedBy;
  final String respondedBy;
  final DateTime? respondedAt;
  final String lastMessageText;
  final String lastMessageSenderId;
  final DateTime? lastMessageAt;
  final DateTime? updatedAt;

  bool get isGroup => type == 'group';

  int unreadCountFor(String uid) => unreadCounts[uid] ?? 0;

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
    final lastMessageText = (data['lastMessageText'] as String?) ?? '';
    final rawRespondedAt = data['respondedAt'];
    final rawLastMessageAt = data['lastMessageAt'];
    final rawUpdatedAt = data['updatedAt'];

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
      participantInfo: participantInfo,
      unreadCounts: unreadCounts,
      initiatedBy: (data['initiatedBy'] as String?) ?? '',
      respondedBy: (data['respondedBy'] as String?) ?? '',
      respondedAt: rawRespondedAt is Timestamp ? rawRespondedAt.toDate() : null,
      lastMessageText: lastMessageText,
      lastMessageSenderId: (data['lastMessageSenderId'] as String?) ?? '',
      lastMessageAt: rawLastMessageAt is Timestamp
          ? rawLastMessageAt.toDate()
          : null,
      updatedAt: rawUpdatedAt is Timestamp ? rawUpdatedAt.toDate() : null,
    );
  }
}
