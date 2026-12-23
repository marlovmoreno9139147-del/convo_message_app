import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/support_ticket.dart';

class SupportFailure implements Exception {
  const SupportFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class SupportService {
  SupportService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static const String appVersion = '1.0.0';
  static const int minSubjectLength = 4;
  static const int maxSubjectLength = 80;
  static const int minMessageLength = 12;
  static const int maxMessageLength = 1000;

  CollectionReference<Map<String, dynamic>> get _tickets =>
      _firestore.collection('support_tickets');

  Future<void> submitTicket({
    required SupportCategory category,
    required String subject,
    required String message,
    String? displayName,
    String? email,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const SupportFailure('Please sign in to submit a request.');
    }

    final cleanSubject = subject.trim();
    final cleanMessage = message.trim();

    if (cleanSubject.length < minSubjectLength ||
        cleanSubject.length > maxSubjectLength) {
      throw const SupportFailure(
        'Subject must be between $minSubjectLength and $maxSubjectLength characters.',
      );
    }

    if (cleanMessage.length < minMessageLength ||
        cleanMessage.length > maxMessageLength) {
      throw const SupportFailure(
        'Message must be between $minMessageLength and $maxMessageLength characters.',
      );
    }

    final resolvedEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim()
        : (user.email ?? '');
    final resolvedName = (displayName != null && displayName.trim().isNotEmpty)
        ? displayName.trim()
        : (user.displayName ?? '');
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;

    try {
      await _tickets.add({
        'uid': user.uid,
        'email': resolvedEmail,
        'displayName': resolvedName,
        'category': category.value,
        'subject': cleanSubject,
        'message': cleanMessage,
        'platform': platform,
        'appVersion': appVersion,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw SupportFailure(_mapFirebaseError(e));
    }
  }

  String _mapFirebaseError(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' =>
        'Permission denied. Check your Firestore rules for support_tickets.',
      'unavailable' ||
      'network-request-failed' => 'Network error. Please try again.',
      _ => e.message ?? 'Could not submit your request right now.',
    };
  }
}