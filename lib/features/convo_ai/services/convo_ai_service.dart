import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../models/ai_message.dart';

class ConvoAiFailure implements Exception {
  const ConvoAiFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service powering Convo AI through **Firebase AI Logic** (`firebase_ai`).
///
/// Maintains a multi-turn [ChatSession] so follow-up prompts stay in context,
/// and exposes both [sendMessage] and [sendMessageStream].
class ConvoAiService {
  ConvoAiService({
    String modelName = defaultModelName,
    String systemInstruction = defaultSystemInstruction,
    ThinkingLevel thinkingLevel = ThinkingLevel.minimal,
    GenerativeModel? model,
    List<AiMessage> initialHistory = const <AiMessage>[],
  }) : _model =
           model ??
           FirebaseAI.googleAI().generativeModel(
             model: modelName,
             systemInstruction: Content.system(systemInstruction),
             generationConfig: GenerationConfig(
               maxOutputTokens: 2048,
               thinkingConfig: ThinkingConfig.withThinkingLevel(thinkingLevel),
             ),
           ) {
    _chat = _model.startChat(
      history: initialHistory
          .where(
            (message) => !message.isError && message.text.trim().isNotEmpty,
          )
          .map(
            (message) => message.isUser
                ? Content.text(message.text)
                : Content.model([TextPart(message.text)]),
          )
          .toList(),
    );
  }

  static const String defaultModelName = 'gemini-helium';

  static const String defaultSystemInstruction =
      'You are Convo AI, a friendly, concise, and helpful assistant built into '
      'the Convo messaging app. Help users draft and polish messages, brainstorm '
      'group chat names, summarize ideas, and answer everyday questions clearly. '
      'Keep replies natural, easy to read on mobile, and avoid unnecessary filler.';

  final GenerativeModel _model;
  late ChatSession _chat;

  /// Clears conversation memory and starts a fresh [ChatSession].
  void resetChat() {
    _chat = _model.startChat();
  }

  /// Sends [prompt] in the active chat session and returns the complete reply.
  Future<String> sendMessage(String prompt) async {
    final cleaned = prompt.trim();
    if (cleaned.isEmpty) {
      throw const ConvoAiFailure('Please enter a message first.');
    }

    try {
      final response = await _chat.sendMessage(Content.text(cleaned));
      final text = response.text?.trim() ?? '';
      if (text.isEmpty) {
        throw const ConvoAiFailure(
          'I could not generate a reply for that. Try rephrasing your prompt.',
        );
      }
      return text;
    } on ConvoAiFailure {
      rethrow;
    } on FirebaseAIException catch (e) {
      throw ConvoAiFailure(_mapFirebaseAiError(e));
    } catch (e) {
      debugPrint('ConvoAiService.sendMessage error: $e');
      throw ConvoAiFailure(_mapGenericError(e));
    }
  }

  /// Streams incremental text chunks for [prompt] so the UI updates smoothly
  /// as Gemini generates its reply.
  Stream<String> sendMessageStream(String prompt) async* {
    final cleaned = prompt.trim();
    if (cleaned.isEmpty) {
      throw const ConvoAiFailure('Please enter a message first.');
    }

    try {
      var receivedAny = false;
      final stream = _chat.sendMessageStream(Content.text(cleaned));
      await for (final chunk in stream) {
        final piece = chunk.text;
        if (piece != null && piece.isNotEmpty) {
          receivedAny = true;
          yield piece;
        }
      }

      if (!receivedAny) {
        throw const ConvoAiFailure(
          'I could not generate a reply for that. Try rephrasing your prompt.',
        );
      }
    } on ConvoAiFailure {
      rethrow;
    } on FirebaseAIException catch (e) {
      throw ConvoAiFailure(_mapFirebaseAiError(e));
    } catch (e) {
      debugPrint('ConvoAiService.sendMessageStream error: $e');
      throw ConvoAiFailure(_mapGenericError(e));
    }
  }

  String _mapFirebaseAiError(FirebaseAIException error) {
    debugPrint('FirebaseAIException: ${error.runtimeType} - ${error.message}');
    final lower = error.message.toLowerCase();
    if (lower.contains('app check') || lower.contains('appcheck')) {
      return 'App Check verification failed. Register your debug token in Firebase Console.';
    }

    return switch (error) {
      InvalidApiKey() =>
        'Firebase AI API key is invalid. Check your Firebase project settings.',
      ServiceApiNotEnabled() =>
        'Firebase AI Logic is not enabled yet for this project.',
      QuotaExceeded() =>
        'Convo AI has hit its usage limit for now. Please try again shortly.',
      UnsupportedUserLocation() =>
        'Convo AI is not available in your current region.',
      ServerException() =>
        'Convo AI is temporarily unavailable. Please try again.',
      _ =>
        error.message.trim().isNotEmpty
            ? error.message.trim()
            : 'Could not reach Convo AI right now. Please try again.',
    };
  }

  String _mapGenericError(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('app check') || raw.contains('appcheck')) {
      return 'App Check verification failed. Register your debug token in Firebase Console.';
    }
    if (raw.contains('socket') ||
        raw.contains('network') ||
        raw.contains('failed host lookup')) {
      return 'Network error. Check your internet connection and try again.';
    }
    return 'Could not get a response right now. Please try again.';
  }
}
