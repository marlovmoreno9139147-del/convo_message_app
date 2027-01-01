import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'message_attachment.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.type = 'text',
    this.createdAt,
    this.reactions = const <String, String>{},
    this.isDeleted = false,
    this.deletedFor = const <String>[],
    this.attachment,
    this.linkPreview,
    this.uploadStatus = MessageUploadStatus.sent,
    this.localFilePath,
    this.localBytes,
  });

  final String id;
  final String senderId;
  final String text;
  final String type;

  /// Null briefly while Firestore resolves `FieldValue.serverTimestamp()`.
  final DateTime? createdAt;

  /// Map of `uid -> emoji` representing each participant's reaction.
  final Map<String, String> reactions;

  /// True when the sender deleted this message for everyone.
  final bool isDeleted;

  /// UIDs of users who chose "Delete for me" on this message.
  final List<String> deletedFor;

  final MessageAttachment? attachment;
  final MessageLinkPreview? linkPreview;

  /// Client-only fields used while rendering optimistic uploads or retries.
  final MessageUploadStatus uploadStatus;
  final String? localFilePath;
  final Uint8List? localBytes;

  ChatMessageType get messageType => ChatMessageType.fromValue(type);

  bool get isPending =>
      createdAt == null || uploadStatus == MessageUploadStatus.sending;

  bool get isUploadFailed => uploadStatus == MessageUploadStatus.failed;

  bool get hasAttachment => attachment != null;

  bool get hasLinkPreview => linkPreview != null;

  bool get hasReactions => reactions.isNotEmpty;

  bool isDeletedFor(String? uid) =>
      uid != null && uid.isNotEmpty && deletedFor.contains(uid);

  int get totalReactions => reactions.length;

  String? reactionFor(String uid) => reactions[uid];

  /// Single source of truth for thread list previews and notification snippets.
  String get previewLabel => buildPreviewLabel(
        type: messageType,
        text: text,
        attachment: attachment,
        linkPreview: linkPreview,
      );

  static String buildPreviewLabel({
    required ChatMessageType type,
    required String text,
    MessageAttachment? attachment,
    MessageLinkPreview? linkPreview,
  }) {
    final trimmed = text.trim();
    return switch (type) {
      ChatMessageType.image => trimmed.isNotEmpty ? trimmed : 'Sent a photo',
      ChatMessageType.voice =>
        (attachment?.durationMs ?? 0) > 0
            ? 'Voice message (${attachment!.formattedDuration})'
            : 'Voice message',
      ChatMessageType.file =>
        (attachment?.fileName.trim().isNotEmpty ?? false)
            ? 'Sent a file: ${attachment!.fileName.trim()}'
            : 'Sent a file',
      ChatMessageType.link =>
        trimmed.isNotEmpty
            ? trimmed
            : (linkPreview?.url ?? 'Shared a link'),
      ChatMessageType.text => trimmed,
    };
  }

  /// Returns emoji counts sorted by frequency descending.
  List<MapEntry<String, int>> get reactionCounts {
    final counts = <String, int>{};
    for (final emoji in reactions.values) {
      final clean = emoji.trim();
      if (clean.isEmpty) continue;
      counts[clean] = (counts[clean] ?? 0) + 1;
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  factory ChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawCreatedAt = data['createdAt'];
    final rawReactions = data['reactions'];
    final rawDeletedFor = data['deletedFor'];
    final rawAttachment = data['attachment'];
    final rawLinkPreview = data['linkPreview'];

    final reactions = <String, String>{};
    if (rawReactions is Map) {
      rawReactions.forEach((key, value) {
        if (key is String && value is String && value.trim().isNotEmpty) {
          reactions[key] = value.trim();
        }
      });
    }

    return ChatMessage(
      id: doc.id,
      senderId: (data['senderId'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      type: (data['type'] as String?) ?? 'text',
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
      reactions: reactions,
      isDeleted: data['isDeleted'] == true,
      deletedFor: rawDeletedFor is List
          ? rawDeletedFor.whereType<String>().toList()
          : const <String>[],
      attachment:
          rawAttachment is Map
              ? MessageAttachment.fromMap(rawAttachment)
              : null,
      linkPreview:
          rawLinkPreview is Map
              ? MessageLinkPreview.fromMap(rawLinkPreview)
              : null,
      uploadStatus: MessageUploadStatus.sent,
    );
  }
}