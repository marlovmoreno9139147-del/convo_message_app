import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_message.dart';

/// Persists Convo AI conversation history per signed-in user in
/// [SharedPreferences] so messages survive app restarts and screen closes
/// until the user explicitly deletes the chat.
class ConvoAiHistoryStore {
  ConvoAiHistoryStore._();

  static final ConvoAiHistoryStore instance = ConvoAiHistoryStore._();
  static const String _storagePrefix = 'convo_ai_history_';

  final Map<String, ValueNotifier<List<AiMessage>>> _notifiers = {};

  ValueListenable<List<AiMessage>> listenableFor(String uid) {
    return _notifierFor(uid);
  }

  ValueNotifier<List<AiMessage>> _notifierFor(String uid) {
    return _notifiers.putIfAbsent(
      uid,
      () => ValueNotifier<List<AiMessage>>(const <AiMessage>[]),
    );
  }

  Future<List<AiMessage>> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_storagePrefix$uid');
    if (raw == null || raw.trim().isEmpty) {
      _notifierFor(uid).value = const <AiMessage>[];
      return const <AiMessage>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <AiMessage>[];
      final messages = decoded
          .whereType<Map>()
          .map((item) => AiMessage.fromJson(Map<String, dynamic>.from(item)))
          .where((msg) => msg.text.trim().isNotEmpty)
          .toList();
      _notifierFor(uid).value = List.unmodifiable(messages);
      return messages;
    } catch (_) {
      return const <AiMessage>[];
    }
  }

  Future<void> save(String uid, List<AiMessage> messages) async {
    final persistable = messages.where((m) => !m.isError).toList();
    _notifierFor(uid).value = List.unmodifiable(persistable);

    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(persistable.map((m) => m.toJson()).toList());
    await prefs.setString('$_storagePrefix$uid', encoded);
  }

  Future<void> clear(String uid) async {
    _notifierFor(uid).value = const <AiMessage>[];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_storagePrefix$uid');
  }
}
