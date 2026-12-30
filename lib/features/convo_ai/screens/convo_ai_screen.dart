import 'package:flutter/material.dart';

import '../../../core/theme/convo_palette.dart';
import '../models/ai_message.dart';
import '../widgets/molecules/ai_app_bar.dart';
import '../widgets/molecules/ai_composer_bar.dart';
import '../widgets/organisms/ai_message_list.dart';
import '../widgets/organisms/ai_welcome_view.dart';

/// UI-only Convo AI chatbot screen.
///
/// Provide [onSendMessage] when wiring up **Firebase AI Logic** (e.g., Gemini
/// `GenerativeModel.generateContent` / `ChatSession.sendMessage`). When omitted,
/// the screen runs in preview mode with a friendly placeholder reply.
class ConvoAiScreen extends StatefulWidget {
  const ConvoAiScreen({
    super.key,
    this.onSendMessage,
  });

  final Future<String> Function(String prompt, List<AiMessage> history)?
      onSendMessage;

  @override
  State<ConvoAiScreen> createState() => _ConvoAiScreenState();
}

class _ConvoAiScreenState extends State<ConvoAiScreen> {
  final TextEditingController _composerController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<AiMessage> _messages = [];
  bool _hasDraft = false;
  bool _isThinking = false;
  int _msgSeq = 0;

  @override
  void initState() {
    super.initState();
    _composerController.addListener(_onDraftChanged);
  }

  @override
  void dispose() {
    _composerController.removeListener(_onDraftChanged);
    _composerController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onDraftChanged() {
    final hasText = _composerController.text.trim().isNotEmpty;
    if (hasText != _hasDraft) {
      setState(() => _hasDraft = hasText);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendPrompt(String rawText) async {
    final prompt = rawText.trim();
    if (prompt.isEmpty || _isThinking) return;

    _composerController.clear();
    final userMessage = AiMessage(
      id: 'ai_u_${++_msgSeq}',
      role: AiMessageRole.user,
      text: prompt,
      createdAt: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
      _isThinking = true;
    });
    _scrollToBottom();

    try {
      final handler = widget.onSendMessage;
      final String replyText;
      if (handler != null) {
        replyText = await handler(prompt, List.unmodifiable(_messages));
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        replyText =
            'Convo AI UI is ready! Connect the `onSendMessage` callback to Firebase AI Logic to receive live responses.';
      }

      if (!mounted) return;
      setState(() {
        _messages.add(
          AiMessage(
            id: 'ai_a_${++_msgSeq}',
            role: AiMessageRole.assistant,
            text: replyText,
            createdAt: DateTime.now(),
          ),
        );
        _isThinking = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          AiMessage(
            id: 'ai_e_${++_msgSeq}',
            role: AiMessageRole.assistant,
            text: 'Could not get a response right now. Please try again.',
            createdAt: DateTime.now(),
            isError: true,
          ),
        );
        _isThinking = false;
      });
    }
    _scrollToBottom();
  }

  void _handleNewChat() {
    if (_isThinking || _messages.isEmpty) return;
    setState(() => _messages.clear());
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          AiAppBar(
            isThinking: _isThinking,
            canReset: _messages.isNotEmpty && !_isThinking,
            onNewChat: _handleNewChat,
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _messages.isEmpty
                    ? AiWelcomeView(
                        onSuggestionTap: (suggestion) =>
                            _sendPrompt(suggestion.prompt),
                      )
                    : AiMessageList(
                        messages: _messages,
                        isThinking: _isThinking,
                        scrollController: _scrollController,
                      ),
              ),
            ),
          ),
          AiComposerBar(
            controller: _composerController,
            canSend: _hasDraft,
            isThinking: _isThinking,
            onSend: () => _sendPrompt(_composerController.text),
          ),
        ],
      ),
    );
  }
}
