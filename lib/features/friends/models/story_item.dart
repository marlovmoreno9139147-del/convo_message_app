import 'package:cloud_firestore/cloud_firestore.dart';

enum StoryReactionType {
  love('love', 'Love', '❤️'),
  like('like', 'Like', '👍'),
  laugh('laugh', 'Laugh', '😂'),
  wow('wow', 'Wow', '😮'),
  sad('sad', 'Sad', '😢'),
  angry('angry', 'Angry', '😠');

  const StoryReactionType(this.value, this.label, this.emoji);

  final String value;
  final String label;
  final String emoji;

  static StoryReactionType? fromValue(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    for (final type in StoryReactionType.values) {
      if (type.value == normalized) return type;
    }
    return null;
  }
}

class StoryViewerEntry {
  const StoryViewerEntry({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.photoUrl,
    this.viewedAt,
    this.reaction,
  });

  final String uid;
  final String displayName;
  final String username;
  final String photoUrl;
  final DateTime? viewedAt;
  final StoryReactionType? reaction;

  bool get hasPhoto => photoUrl.trim().isNotEmpty;
  String get handle => username.trim().isNotEmpty ? '@${username.trim()}' : '';
}

class MutedStoryUser {
  const MutedStoryUser({
    required this.uid,
    required this.displayName,
    required this.photoUrl,
    this.mutedAt,
  });

  final String uid;
  final String displayName;
  final String photoUrl;
  final DateTime? mutedAt;

  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  factory MutedStoryUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final mutedRaw = data['mutedAt'];
    final name = (data['displayName'] as String?)?.trim() ?? '';

    return MutedStoryUser(
      uid: (data['uid'] as String?)?.trim().isNotEmpty == true
          ? (data['uid'] as String).trim()
          : doc.id,
      displayName: name.isNotEmpty ? name : 'Convo User',
      photoUrl: (data['photoUrl'] as String?)?.trim() ?? '',
      mutedAt: mutedRaw is Timestamp ? mutedRaw.toDate() : null,
    );
  }
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.authorPhotoUrl,
    required this.imageUrl,
    required this.caption,
    required this.viewerUids,
    required this.viewedBy,
    this.viewedAtBy = const <String, DateTime>{},
    this.reactions = const <String, StoryReactionType>{},
    this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String authorUid;
  final String authorName;
  final String authorPhotoUrl;
  final String imageUrl;
  final String caption;
  final List<String> viewerUids;
  final List<String> viewedBy;
  final Map<String, DateTime> viewedAtBy;
  final Map<String, StoryReactionType> reactions;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  bool get hasAuthorPhoto => authorPhotoUrl.trim().isNotEmpty;

  DateTime? get effectiveExpiresAt =>
      expiresAt ?? createdAt?.add(const Duration(hours: 24));

  bool isExpired([DateTime? now]) {
    final expiry = effectiveExpiresAt;
    if (expiry == null) return false;
    return !expiry.isAfter(now ?? DateTime.now());
  }

  bool isViewedBy(String uid) => viewedBy.contains(uid);

  StoryReactionType? reactionFor(String uid) => reactions[uid];

  /// Distinct viewers excluding the story author.
  List<String> get nonAuthorViewerUids {
    final seen = <String>{};
    for (final uid in viewedBy) {
      if (uid.trim().isNotEmpty && uid != authorUid) {
        seen.add(uid);
      }
    }
    return seen.toList();
  }

  int get totalViews => nonAuthorViewerUids.length;

  Map<StoryReactionType, int> get reactionCounts {
    final counts = <StoryReactionType, int>{};
    reactions.forEach((uid, type) {
      if (uid == authorUid) return;
      counts[type] = (counts[type] ?? 0) + 1;
    });
    return counts;
  }

  int get totalReactions {
    var total = 0;
    for (final uid in reactions.keys) {
      if (uid != authorUid) total++;
    }
    return total;
  }

  factory StoryItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final created = data['createdAt'];
    final expires = data['expiresAt'];
    final viewerRaw = data['viewerUids'];
    final viewedRaw = data['viewedBy'];
    final viewedAtRaw = data['viewedAtBy'];
    final reactionsRaw = data['reactions'];

    final viewedAtMap = <String, DateTime>{};
    if (viewedAtRaw is Map) {
      viewedAtRaw.forEach((key, value) {
        if (key is String && value is Timestamp) {
          viewedAtMap[key] = value.toDate();
        }
      });
    }

    final reactionMap = <String, StoryReactionType>{};
    if (reactionsRaw is Map) {
      reactionsRaw.forEach((key, value) {
        if (key is String && value is String) {
          final parsed = StoryReactionType.fromValue(value);
          if (parsed != null) {
            reactionMap[key] = parsed;
          }
        }
      });
    }

    return StoryItem(
      id: doc.id,
      authorUid: (data['authorUid'] as String?)?.trim() ?? '',
      authorName: (data['authorName'] as String?)?.trim().isNotEmpty == true
          ? (data['authorName'] as String).trim()
          : 'Convo User',
      authorPhotoUrl: (data['authorPhotoUrl'] as String?)?.trim() ?? '',
      imageUrl: (data['imageUrl'] as String?)?.trim() ?? '',
      caption: (data['caption'] as String?)?.trim() ?? '',
      viewerUids: viewerRaw is List
          ? viewerRaw.whereType<String>().toList()
          : const <String>[],
      viewedBy: viewedRaw is List
          ? viewedRaw.whereType<String>().toList()
          : const <String>[],
      viewedAtBy: viewedAtMap,
      reactions: reactionMap,
      createdAt: created is Timestamp ? created.toDate() : null,
      expiresAt: expires is Timestamp ? expires.toDate() : null,
    );
  }
}

/// Active stories grouped per author so one friend posting several images
/// renders as a single card in the 2-column grid.
class StoryGroup {
  const StoryGroup({
    required this.authorUid,
    required this.authorName,
    required this.authorPhotoUrl,
    required this.stories,
    required this.isMine,
    required this.hasUnseen,
  });

  final String authorUid;
  final String authorName;
  final String authorPhotoUrl;

  /// Chronological oldest-to-newest order for the story viewer.
  final List<StoryItem> stories;
  final bool isMine;
  final bool hasUnseen;

  StoryItem get latest => stories.last;
  bool get hasAuthorPhoto => authorPhotoUrl.trim().isNotEmpty;
}
