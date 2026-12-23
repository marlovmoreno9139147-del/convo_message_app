import 'package:cloud_firestore/cloud_firestore.dart';

enum SupportCategory {
  bug('bug', 'Bug report'),
  account('account', 'Account & login'),
  privacy('privacy', 'Privacy & safety'),
  feedback('feedback', 'Feedback'),
  other('other', 'Other');

  const SupportCategory(this.value, this.label);

  final String value;
  final String label;

  static SupportCategory fromValue(
    Object? raw, {
    SupportCategory fallback = SupportCategory.other,
  }) {
    for (final category in SupportCategory.values) {
      if (category.value == raw) return category;
    }
    return fallback;
  }
}

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.uid,
    required this.email,
    required this.displayName,
    required this.category,
    required this.subject,
    required this.message,
    required this.platform,
    required this.appVersion,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String uid;
  final String email;
  final String displayName;
  final SupportCategory category;
  final String subject;
  final String message;
  final String platform;
  final String appVersion;
  final String status;
  final DateTime? createdAt;

  factory SupportTicket.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawCreatedAt = data['createdAt'];

    return SupportTicket(
      id: doc.id,
      uid: (data['uid'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      displayName: (data['displayName'] as String?) ?? '',
      category: SupportCategory.fromValue(data['category']),
      subject: (data['subject'] as String?) ?? '',
      message: (data['message'] as String?) ?? '',
      platform: (data['platform'] as String?) ?? '',
      appVersion: (data['appVersion'] as String?) ?? '',
      status: (data['status'] as String?) ?? 'open',
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }
}