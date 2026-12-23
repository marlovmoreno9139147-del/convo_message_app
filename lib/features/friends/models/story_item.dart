import 'package:cloud_firestore/cloud_firestore.dart';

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
  final DateTime? createdAt;
  final DateTime? expiresAt;

  bool get hasAuthorPhoto => authorPhotoUrl.trim().isNotEmpty;

  bool isExpired([DateTime? now]) {
    final expiry = expiresAt;
    if (expiry == null) return false;
    return !expiry.isAfter(now ?? DateTime.now());
  }

  bool isViewedBy(String uid) => viewedBy.contains(uid);

  factory StoryItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final created = data['createdAt'];
    final expires = data['expiresAt'];
    final viewerRaw = data['viewerUids'];
    final viewedRaw = data['viewedBy'];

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