import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.type = 'text',
    this.createdAt,
    this.reactions = const <String, String>{},
  });

  final String id;
  final String senderId;
  final String text;
  final String type;

  /// Null briefly while Firestore resolves `FieldValue.serverTimestamp()`.
  final DateTime? createdAt;

  /// Map of `uid -> emoji` representing each participant's reaction.
  final Map<String, String> reactions;

  bool get isPending => createdAt == null;

  bool get hasReactions => reactions.isNotEmpty;

  int get totalReactions => reactions.length;

  String? reactionFor(String uid) => reactions[uid];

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
    );
  }
}
