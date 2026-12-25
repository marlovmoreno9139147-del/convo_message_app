import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../models/chat_message.dart';
import '../models/chat_preference.dart';
import '../models/chat_theme_option.dart';
import '../models/chat_thread.dart';
import '../services/chat_service.dart';
import '../widgets/chat_composer_bar.dart';
import '../widgets/chat_date_separator.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/chat_notice_banner.dart';
import '../widgets/chat_room_app_bar.dart';
import '../widgets/message_request_notice.dart';
import 'chat_info_screen.dart';

class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({super.key, required this.peer, this.initialChatId});

  final UserProfile peer;
  final String? initialChatId;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final ChatService _chatService = ChatService();
  final ProfileService _profileService = ProfileService();
  final TextEditingController _composerController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final Stream<UserProfile?> _peerProfileStream;
  late final Stream<bool> _isBlockedStream;
  Stream<ChatThread?>? _chatThreadStream;
  Stream<List<ChatMessage>>? _messagesStream;
  Stream<ChatPreference>? _chatPrefStream;

  String? _currentUid;
  String? _chatId;
  String? _initError;
  String? _lastMarkedMessageId;

  bool _isInitializing = true;
  bool _isRespondingToRequest = false;
  bool _hasDraft = false;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _peerProfileStream = _profileService.streamProfile(widget.peer.uid);
    _isBlockedStream = _chatService.streamIsPeerBlocked(widget.peer.uid);
    _composerController.addListener(_handleDraftChanged);

    final providedId = widget.initialChatId;
    if (providedId != null && providedId.isNotEmpty) {
      _attachChat(providedId);
    } else {
      _initializeChat();
    }
  }

  @override
  void dispose() {
    _composerController.removeListener(_handleDraftChanged);
    _composerController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleDraftChanged() {
    final hasText = _composerController.text.trim().isNotEmpty;
    if (hasText != _hasDraft) {
      setState(() => _hasDraft = hasText);
    }
  }

  void _attachChat(String chatId) {
    setState(() {
      _chatId = chatId;
      _chatThreadStream = _chatService.streamChatThread(chatId);
      _messagesStream = _chatService.streamMessages(chatId);
      _chatPrefStream = _chatService.streamChatPreference(chatId);
      _isInitializing = false;
      _initError = null;
    });
    _chatService.markChatRead(chatId);
  }

  Future<void> _initializeChat() async {
    setState(() {
      _isInitializing = true;
      _initError = null;
    });

    try {
      final chatId = await _chatService.getOrCreateDirectChat(widget.peer);
      if (!mounted) return;
      _attachChat(chatId);
    } on ChatFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _initError = e.message;
        _isInitializing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _initError = 'Could not open this conversation.';
        _isInitializing = false;
      });
    }
  }

  Future<void> _openChatInfo(UserProfile peer) async {
    final chatId = _chatId;
    if (chatId == null) return;

    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ChatInfoScreen(chatId: chatId, peer: peer),
      ),
    );
    if (deleted == true && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _markIncomingReadIfNeeded(List<ChatMessage> messages) {
    final chatId = _chatId;
    final currentUid = _currentUid;
    if (chatId == null || currentUid == null || messages.isEmpty) return;

    final latest = messages.first;
    if (latest.senderId != currentUid && latest.id != _lastMarkedMessageId) {
      _lastMarkedMessageId = latest.id;
      _chatService.markChatRead(chatId);
    }
  }

  Future<void> _handleToggleReaction(ChatMessage message, String emoji) async {
    final chatId = _chatId;
    if (chatId == null) return;

    try {
      await _chatService.toggleMessageReaction(
        chatId: chatId,
        message: message,
        emoji: emoji,
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update reaction.');
    }
  }

  Future<void> _handleSend() async {
    final chatId = _chatId;
    final text = _composerController.text.trim();
    if (chatId == null || text.isEmpty) return;

    _composerController.clear();
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }

    try {
      await _chatService.sendTextMessage(
        chatId: chatId,
        peerUid: widget.peer.uid,
        text: text,
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      if (_composerController.text.trim().isEmpty) {
        _composerController.text = text;
        _composerController.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
      }
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      if (_composerController.text.trim().isEmpty) {
        _composerController.text = text;
      }
      AppSnackBar.showError(context, 'Failed to send message.');
    }
  }

  Future<void> _handleAcceptRequest() async {
    final chatId = _chatId;
    if (chatId == null || _isRespondingToRequest) return;

    setState(() => _isRespondingToRequest = true);
    try {
      await _chatService.acceptMessageRequest(chatId);
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'Message request accepted. You can chat now.',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isRespondingToRequest = false);
    }
  }

  Future<void> _handleDeclineRequest() async {
    final chatId = _chatId;
    if (chatId == null || _isRespondingToRequest) return;

    setState(() => _isRespondingToRequest = true);
    try {
      await _chatService.declineMessageRequest(chatId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Message request declined.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isRespondingToRequest = false);
    }
  }

  Future<void> _handleBlockFromRequest(UserProfile peer) async {
    final chatId = _chatId;
    if (chatId == null || _isRespondingToRequest) return;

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
            'Block ${peer.displayName}?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'They will not be able to send messages in this conversation or appear in your search results.',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                'Cancel',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                'Block',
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

    setState(() => _isRespondingToRequest = true);
    try {
      await _chatService.blockAndDeclineRequest(chatId: chatId, peer: peer);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, '${peer.displayName} has been blocked.');
      Navigator.of(context).maybePop();
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isRespondingToRequest = false);
    }
  }

  Widget _buildEmptyState(
    UserProfile peer,
    String effectivePeerName,
    ChatThread? thread,
    ConvoPalette palette,
  ) {
    final isFirstRequest =
        thread == null || thread.requestStatus == ChatRequestStatus.none;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppAvatar(size: 76, imageUrl: peer.hasPhoto ? peer.photoUrl : null),
            const SizedBox(height: AppSpacing.md),
            Text(
              effectivePeerName,
              textAlign: TextAlign.center,
              style: AppTextStyles.emptyTitle.copyWith(
                color: palette.textPrimary,
              ),
            ),
            if (peer.username.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                peer.handle,
                style: AppTextStyles.settingsSubtitle.copyWith(
                  color: palette.sectionLabel,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.s12),
            Text(
              isFirstRequest
                  ? 'Say hi to send a message request.'
                  : 'Say hi to start your conversation.',
              textAlign: TextAlign.center,
              style: AppTextStyles.emptySubtitle.copyWith(
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesArea(
    UserProfile peer,
    String effectivePeerName,
    ChatThread? thread,
    ChatThemeOption theme,
    ConvoPalette palette,
  ) {
    final accent = theme.resolveAccent(palette);
    final bubbleGradient = theme.resolveBubbleGradient(palette);

    if (_isInitializing) {
      return Center(child: CircularProgressIndicator(color: accent));
    }

    if (_initError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 40, color: palette.textMuted),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Could not load chat',
                style: AppTextStyles.emptyTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _initError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.emptySubtitle.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: _initializeChat,
                child: Text(
                  'Try again',
                  style: AppTextStyles.toggleLabel.copyWith(
                    color: palette.link,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<ChatPreference>(
      stream: _chatPrefStream,
      builder: (context, prefSnapshot) {
        if (prefSnapshot.connectionState == ConnectionState.waiting &&
            !prefSnapshot.hasData) {
          return Center(child: CircularProgressIndicator(color: accent));
        }

        if (prefSnapshot.hasError) {
          debugPrint(
            'ChatRoom chatPreferences stream error: ${prefSnapshot.error}',
          );
        }
        final preference = prefSnapshot.data ?? ChatPreference.empty;

        return StreamBuilder<List<ChatMessage>>(
          stream: _messagesStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return Center(child: CircularProgressIndicator(color: accent));
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Unable to load messages right now.',
                  style: AppTextStyles.emptySubtitle.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              );
            }

            final allMessages = snapshot.data ?? const <ChatMessage>[];
            final messages = allMessages
                .where((msg) => preference.isMessageVisible(msg.createdAt))
                .toList();

            if (messages.isEmpty) {
              return _buildEmptyState(peer, effectivePeerName, thread, palette);
            }

            _markIncomingReadIfNeeded(messages);

            return ListView.builder(
              controller: _scrollController,
              reverse: true,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final older = index + 1 < messages.length
                    ? messages[index + 1]
                    : null;
                final newer = index - 1 >= 0 ? messages[index - 1] : null;

                final showDateHeader =
                    older == null ||
                    !isSameCalendarDay(older.createdAt, msg.createdAt);
                final isFirstInGroup =
                    showDateHeader || older.senderId != msg.senderId;
                final isLastInGroup =
                    newer == null ||
                    !isSameCalendarDay(newer.createdAt, msg.createdAt) ||
                    newer.senderId != msg.senderId;

                final bubble = ChatMessageBubble(
                  key: ValueKey(msg.id),
                  message: msg,
                  isMine: msg.senderId == _currentUid,
                  isFirstInGroup: isFirstInGroup,
                  isLastInGroup: isLastInGroup,
                  currentUid: _currentUid,
                  onReact: (emoji) => _handleToggleReaction(msg, emoji),
                  accentColor: accent,
                  bubbleGradient: bubbleGradient,
                  bubbleEffect: theme.effect,
                  bubbleGradientColors: theme.gradientColors,
                );

                if (!showDateHeader) return bubble;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ChatDateSeparator(
                      label: formatChatDateLabel(msg.createdAt),
                    ),
                    bubble,
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBottomDock({
    required UserProfile peer,
    required String effectivePeerName,
    required ChatThread? thread,
    required ChatThemeOption theme,
    required bool isPeerBlocked,
    required ConvoPalette palette,
  }) {
    final uid = _currentUid ?? '';
    final accent = theme.resolveAccent(palette);

    if (isPeerBlocked) {
      return MessageRequestClosedNotice(
        key: const ValueKey('blocked'),
        title: 'You blocked ${peer.displayName}',
        subtitle: 'Unblock them in Privacy settings to continue this chat.',
      );
    }

    if (thread != null && thread.isIncomingRequest(uid)) {
      return MessageRequestNotice(
        key: const ValueKey('incoming-request'),
        peer: peer,
        isBusy: _isRespondingToRequest,
        onAccept: _handleAcceptRequest,
        onDecline: _handleDeclineRequest,
        onBlock: () => _handleBlockFromRequest(peer),
      );
    }

    if (thread != null && thread.requestStatus == ChatRequestStatus.declined) {
      final declinedByMe = thread.isDeclinedBy(uid);
      return MessageRequestClosedNotice(
        key: ValueKey(declinedByMe ? 'declined-me' : 'declined-other'),
        title: declinedByMe
            ? 'You declined this message request'
            : 'Message request declined',
        subtitle: declinedByMe
            ? 'Replies are turned off for this chat unless you accept it.'
            : 'You can no longer send messages in this conversation.',
        actionLabel: declinedByMe ? 'Accept anyway' : null,
        onAction: declinedByMe ? _handleAcceptRequest : null,
        isBusy: _isRespondingToRequest,
      );
    }

    Widget? noticeBanner;
    if (thread != null && thread.requestStatus == ChatRequestStatus.none) {
      noticeBanner = ChatNoticeBanner(
        icon: Icons.mark_chat_unread_outlined,
        accentColor: accent,
        message:
            '$effectivePeerName will be asked to accept your message before replying.',
      );
    } else if (thread != null && thread.isOutgoingRequest(uid)) {
      noticeBanner = ChatNoticeBanner(
        icon: Icons.hourglass_top_rounded,
        accentColor: accent,
        message:
            'Message request sent. Waiting for $effectivePeerName to accept.',
      );
    }

    return Column(
      key: const ValueKey('composer'),
      mainAxisSize: MainAxisSize.min,
      children: [
        ?noticeBanner,
        ChatComposerBar(
          controller: _composerController,
          canSend: _hasDraft,
          isEnabled: _chatId != null && !_isInitializing,
          accentColor: accent,
          onSend: _handleSend,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return StreamBuilder<UserProfile?>(
      stream: _peerProfileStream,
      builder: (context, peerSnapshot) {
        final peer = peerSnapshot.data ?? widget.peer;

        return StreamBuilder<bool>(
          stream: _isBlockedStream,
          builder: (context, blockedSnapshot) {
            final isPeerBlocked = blockedSnapshot.data ?? false;

            return StreamBuilder<ChatThread?>(
              stream: _chatThreadStream,
              builder: (context, threadSnapshot) {
                final thread = threadSnapshot.data;
                final theme = thread?.theme ?? ChatThemeOption.defaultTheme;
                final peerNickname = thread?.nicknameFor(peer.uid);
                final effectivePeerName = peerNickname ?? peer.displayName;

                return Scaffold(
                  backgroundColor: palette.background,
                  body: Column(
                    children: [
                      ChatRoomAppBar(
                        peer: peer,
                        displayNameOverride: peerNickname,
                        onInfoPressed: () => _openChatInfo(peer),
                      ),
                      Expanded(
                        child: _buildMessagesArea(
                          peer,
                          effectivePeerName,
                          thread,
                          theme,
                          palette,
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) =>
                            SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.2),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: _buildBottomDock(
                          peer: peer,
                          effectivePeerName: effectivePeerName,
                          thread: thread,
                          theme: theme,
                          isPeerBlocked: isPeerBlocked,
                          palette: palette,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
