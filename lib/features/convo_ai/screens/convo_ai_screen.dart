import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../models/ai_message.dart';
import '../services/convo_ai_history_store.dart';
import '../services/convo_ai_service.dart';
import '../widgets/molecules/ai_app_bar.dart';
import '../widgets/molecules/ai_composer_bar.dart';
import '../widgets/organisms/ai_message_list.dart';
import '../widgets/organisms/ai_welcome_view.dart';

/// Convo AI chatbot screen backed by **Firebase AI Logic** ([ConvoAiService]).
///
/// Conversation history is persisted per signed-in user in [ConvoAiHistoryStore]
/// so chats survive closing the screen or restarting the app until explicitly
/// deleted.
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

  ConvoAiService? _aiService;
  final List<AiMessage> _messages = [];
  String? _uid;
  bool _isLoadingHistory = true;
  bool _hasDraft = false;
  bool _isThinking = false;
  int _msgSeq = 0;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _composerController.addListener(_onDraftChanged);
    _loadHistory();
  }

  @override
  void dispose() {
    _composerController.removeListener(_onDraftChanged);
    _composerController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final uid = _uid;
    if (uid == null) {
      if (mounted) setState(() => _isLoadingHistory = false);
      return;
    }

    final saved = await ConvoAiHistoryStore.instance.load(uid);
    if (!mounted) return;
    setState(() {
      _messages
        ..clear()
        ..addAll(saved);
      _msgSeq = saved.length;
      _isLoadingHistory = false;
    });
    if (saved.isNotEmpty) {
      _scrollToBottom(animated: false);
    }
  }

  Future<void> _persistHistory() async {
    final uid = _uid;
    if (uid == null) return;
    await ConvoAiHistoryStore.instance.save(uid, _messages);
  }

  ConvoAiService _ensureAiService() =>
      _aiService ??= ConvoAiService(initialHistory: _messages);

  void _onDraftChanged() {
    final hasText = _composerController.text.trim().isNotEmpty;
    if (hasText != _hasDraft) {
      setState(() => _hasDraft = hasText);
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animated) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  Future<void> _sendPrompt(String rawText) async {
    final prompt = rawText.trim();
    if (prompt.isEmpty || _isThinking || _isLoadingHistory) return;

    _composerController.clear();
    final service = widget.onSendMessage == null ? _ensureAiService() : null;
    final userMessage = AiMessage(
      id: 'ai_u_${DateTime.now().microsecondsSinceEpoch}_${++_msgSeq}',
      role: AiMessageRole.user,
      text: prompt,
      createdAt: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
      _isThinking = true;
    });
    await _persistHistory();
    _scrollToBottom();

    final handler = widget.onSendMessage;
    if (handler != null) {
      await _sendWithCustomHandler(handler, prompt);
      return;
    }

    await _sendWithFirebaseAi(service!, prompt);
  }

  Future<void> _sendWithCustomHandler(
    Future<String> Function(String prompt, List<AiMessage> history) handler,
    String prompt,
  ) async {
    try {
      final replyText = await handler(prompt, List.unmodifiable(_messages));
      if (!mounted) return;
      setState(() {
        _messages.add(
          AiMessage(
            id: 'ai_a_${DateTime.now().microsecondsSinceEpoch}_${++_msgSeq}',
            role: AiMessageRole.assistant,
            text: replyText,
            createdAt: DateTime.now(),
          ),
        );
        _isThinking = false;
      });
      await _persistHistory();
    } on ConvoAiFailure catch (e) {
      _appendError(e.message);
    } catch (_) {
      _appendError('Could not get a response right now. Please try again.');
    }
    _scrollToBottom();
  }

  Future<void> _sendWithFirebaseAi(
    ConvoAiService service,
    String prompt,
  ) async {
    final replyId =
        'ai_a_${DateTime.now().microsecondsSinceEpoch}_${++_msgSeq}';
    final buffer = StringBuffer();
    int? replyIndex;

    try {
      await for (final chunk in service.sendMessageStream(prompt)) {
        if (!mounted) return;
        buffer.write(chunk);
        final currentText = buffer.toString();

        setState(() {
          if (replyIndex == null) {
            replyIndex = _messages.length;
            _messages.add(
              AiMessage(
                id: replyId,
                role: AiMessageRole.assistant,
                text: currentText,
                createdAt: DateTime.now(),
              ),
            );
          } else {
            _messages[replyIndex!] = AiMessage(
              id: replyId,
              role: AiMessageRole.assistant,
              text: currentText,
              createdAt: _messages[replyIndex!].createdAt,
            );
          }
        });
        _scrollToBottom(animated: false);
      }

      if (!mounted) return;
      if (replyIndex == null) {
        _appendError('No response received. Please try again.');
      } else {
        setState(() => _isThinking = false);
        await _persistHistory();
      }
    } on ConvoAiFailure catch (e) {
      if (replyIndex != null && mounted) {
        setState(() => _messages.removeAt(replyIndex!));
      }
      _appendError(e.message);
    } catch (_) {
      if (replyIndex != null && mounted) {
        setState(() => _messages.removeAt(replyIndex!));
      }
      _appendError('Could not get a response right now. Please try again.');
    }
    _scrollToBottom();
  }

  void _appendError(String message) {
    if (!mounted) return;
    setState(() {
      _messages.add(
        AiMessage(
          id: 'ai_e_${DateTime.now().microsecondsSinceEpoch}_${++_msgSeq}',
          role: AiMessageRole.assistant,
          text: message,
          createdAt: DateTime.now(),
          isError: true,
        ),
      );
      _isThinking = false;
    });
  }

  Future<void> _handleDeleteChat() async {
    if (_isThinking || _messages.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;

        return AlertDialog(
          backgroundColor: palette.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            side: BorderSide(color: palette.cardBorder),
          ),
          title: Text(
            'Delete Convo AI chat?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'This will permanently clear your conversation history with Convo AI.',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Delete',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.dangerText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final uid = _uid;
    if (uid != null) {
      await ConvoAiHistoryStore.instance.clear(uid);
    }
    _aiService?.resetChat();
    if (!mounted) return;
    setState(() => _messages.clear());
    AppSnackBar.showSuccess(context, 'Convo AI chat deleted.');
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
            onNewChat: _handleDeleteChat,
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _isLoadingHistory
                    ? Center(
                        child: CircularProgressIndicator(
                          color: palette.primary,
                        ),
                      )
                    : _messages.isEmpty
                    ? AiWelcomeView(
                        onSuggestionTap: (suggestion) =>
                            _sendPrompt(suggestion.prompt),
                      )
                    : AiMessageList(
                        messages: _messages,
                        isThinking: _isThinking &&
                            (_messages.isEmpty || _messages.last.isUser),
                        scrollController: _scrollController,
                      ),
              ),
            ),
          ),
          AiComposerBar(
            controller: _composerController,
            canSend: _hasDraft,
            isThinking: _isThinking || _isLoadingHistory,
            onSend: () => _sendPrompt(_composerController.text),
          ),
        ],
      ),
    );
  }
}
