import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../notifications/services/push_notification_service.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../models/chat_message.dart';
import '../models/chat_preference.dart';
import '../models/chat_theme_option.dart';
import '../models/chat_thread.dart';
import '../models/message_attachment.dart';
import '../services/chat_attachment_controller.dart';
import '../services/chat_service.dart';
import '../widgets/attachments/organisms/attachment_picker_sheet.dart';
import '../widgets/attachments/organisms/full_screen_image_viewer.dart';
import '../widgets/attachments/organisms/mic_permission_dialog.dart';
import '../widgets/chat_composer_bar.dart';
import '../widgets/chat_date_separator.dart';
import '../widgets/group/molecules/group_chat_app_bar.dart';
import '../widgets/group/molecules/group_message_row.dart';
import '../widgets/pinned_message_banner.dart';
import 'group_chat_info_screen.dart';

class GroupChatRoomScreen extends StatefulWidget {
  const GroupChatRoomScreen({
    super.key,
    required this.chatId,
    this.initialThread,
  });

  final String chatId;
  final ChatThread? initialThread;

  @override
  State<GroupChatRoomScreen> createState() => _GroupChatRoomScreenState();
}

class _GroupChatRoomScreenState extends State<GroupChatRoomScreen>
    with WidgetsBindingObserver {
  final ChatService _chatService = ChatService();
  final ProfileService _profileService = ProfileService();
  final TextEditingController _composerController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final ChatAttachmentController _attachments;
  late final Stream<ChatThread?> _threadStream;
  late final Stream<List<ChatMessage>> _messagesStream;
  late final Stream<ChatPreference> _prefStream;

  final Map<String, UserProfile> _liveProfiles = {};
  final Map<String, StreamSubscription<UserProfile?>> _profileSubs = {};
  Timer? _presenceRefreshTimer;

  String? _currentUid;
  String? _lastMarkedMessageId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _threadStream = _chatService.streamChatThread(widget.chatId);
    _messagesStream = _chatService.streamMessages(widget.chatId);
    _prefStream = _chatService.streamChatPreference(widget.chatId);

    _attachments = ChatAttachmentController(
      chatService: _chatService,
      composerController: _composerController,
      isGroup: true,
      getChatId: () => widget.chatId,
      getCurrentUid: () => _currentUid,
      onScrollToBottom: _scrollToBottom,
      onError: (msg) {
        if (mounted) AppSnackBar.showError(context, msg);
      },
      onPermissionPermanentlyDenied: (msg) {
        if (mounted) showMicPermissionDialog(context, msg);
      },
    );

    _chatService.markChatRead(widget.chatId);
    PushNotificationService.instance.setActiveChatId(widget.chatId);

    if (widget.initialThread != null) {
      _syncMemberSubscriptions(widget.initialThread!.participantIds);
    }

    _presenceRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _attachments.handleAppLifecycleState(state);
  }

  @override
  void dispose() {
    PushNotificationService.instance.clearActiveChatId(widget.chatId);
    WidgetsBinding.instance.removeObserver(this);
    _presenceRefreshTimer?.cancel();
    for (final sub in _profileSubs.values) {
      sub.cancel();
    }
    _profileSubs.clear();
    _attachments.dispose();
    _composerController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _handleAttachPressed() async {
    final action = await showAttachmentPickerSheet(context);
    if (action == null || !mounted) return;
    await _attachments.pickFromAction(action);
  }

  void _syncMemberSubscriptions(List<String> memberIds) {
    final targetSet = memberIds.toSet();
    final removed = _profileSubs.keys
        .where((uid) => !targetSet.contains(uid))
        .toList();
    for (final uid in removed) {
      _profileSubs.remove(uid)?.cancel();
      _liveProfiles.remove(uid);
    }

    for (final uid in targetSet) {
      if (_profileSubs.containsKey(uid)) continue;
      _profileSubs[uid] = _profileService.streamProfile(uid).listen((profile) {
        if (!mounted || profile == null) return;
        setState(() => _liveProfiles[uid] = profile);
      }, onError: (_) {});
    }
  }

  void _markIncomingReadIfNeeded(List<ChatMessage> messages) {
    final currentUid = _currentUid;
    if (currentUid == null || messages.isEmpty) return;

    final latest = messages.first;
    if (latest.senderId != currentUid && latest.id != _lastMarkedMessageId) {
      _lastMarkedMessageId = latest.id;
      _chatService.markChatRead(widget.chatId);
    PushNotificationService.instance.setActiveChatId(widget.chatId);
    }
  }

  int _activeMemberCount(ChatThread thread) {
    var count = 0;
    for (final uid in thread.participantIds) {
      if (uid == _currentUid) continue;
      final profile = _liveProfiles[uid];
      if (profile != null && profile.isVisibleOnline) {
        count++;
      }
    }
    return count;
  }

  Future<void> _handlePinToggle(ChatMessage message, ChatThread? thread) async {
    final isPinned = thread?.pinnedMessageId == message.id;
    try {
      if (isPinned) {
        await _chatService.unpinMessage(widget.chatId);
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Message unpinned.');
      } else {
        await _chatService.pinMessage(chatId: widget.chatId, message: message);
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Message pinned.');
      }
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update pinned message.');
    }
  }

  Future<void> _handleUnpinBanner() async {
    try {
      await _chatService.unpinMessage(widget.chatId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Message unpinned.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not unpin message.');
    }
  }

  Future<void> _handleDeleteForMe(ChatMessage message) async {
    try {
      await _chatService.deleteMessageForMe(
        chatId: widget.chatId,
        messageId: message.id,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Message removed for you.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not delete message.');
    }
  }

  Future<void> _handleDeleteForEveryone(ChatMessage message) async {
    try {
      await _chatService.deleteMessageForEveryone(
        chatId: widget.chatId,
        message: message,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Message deleted for everyone.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not delete message.');
    }
  }

  Future<void> _handleToggleReaction(ChatMessage message, String emoji) async {
    try {
      await _chatService.toggleMessageReaction(
        chatId: widget.chatId,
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

  Future<void> _openGroupInfo(ChatThread thread, ChatThemeOption theme) async {
    await _attachments.stopMedia();
    if (!mounted) return;

    final exited = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            GroupChatInfoScreen(chatId: widget.chatId, initialThread: thread),
      ),
    );
    if (exited == true && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  String _senderNameFor(ChatThread? thread, String senderId) {
    final live = _liveProfiles[senderId];
    if (live != null && live.displayName.trim().isNotEmpty) {
      return live.displayName.trim();
    }
    final info = thread?.participantInfo[senderId];
    if (info != null && info.displayName.trim().isNotEmpty) {
      return info.displayName.trim();
    }
    return 'Member';
  }

  String? _senderPhotoFor(ChatThread? thread, String senderId) {
    final live = _liveProfiles[senderId];
    if (live != null) {
      return live.hasPhoto ? live.photoUrl : null;
    }
    final info = thread?.participantInfo[senderId];
    return info?.hasPhoto == true ? info!.photoUrl : null;
  }

  Widget _buildEmptyState(
    ConvoPalette palette,
    ChatThread? thread,
    Color accent,
  ) {
    final title = thread?.displayTitle(_currentUid ?? '') ?? 'your group';
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(
                  alpha: context.isDarkMode ? 0.18 : 0.12,
                ),
              ),
              child: Icon(Icons.groups_rounded, size: 34, color: accent),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Welcome to $title',
              textAlign: TextAlign.center,
              style: AppTextStyles.emptyTitle.copyWith(
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Send the first message to start chatting with everyone.',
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return StreamBuilder<ChatThread?>(
      stream: _threadStream,
      builder: (context, threadSnapshot) {
        final thread = threadSnapshot.data ?? widget.initialThread;
        if (thread != null) {
          _syncMemberSubscriptions(thread.participantIds);
        }

        final theme = thread?.theme ?? ChatThemeOption.defaultTheme;
        final accent = theme.resolveAccent(palette);
        final bubbleGradient = theme.resolveBubbleGradient(palette);
        final title = thread?.displayTitle(_currentUid ?? '') ?? 'Group Chat';
        final memberCount = thread?.participantIds.length ?? 0;
        final activeCount = thread != null ? _activeMemberCount(thread) : 0;

        return Scaffold(
          backgroundColor: palette.background,
          body: Column(
            children: [
              GroupChatAppBar(
                title: title,
                memberCount: memberCount,
                activeCount: activeCount,
                groupPhotoUrl: thread?.hasGroupPhoto == true
                    ? thread!.groupPhotoUrl
                    : null,
                onHeaderTap: thread != null
                    ? () => _openGroupInfo(thread, theme)
                    : null,
                onInfoPressed: thread != null
                    ? () => _openGroupInfo(thread, theme)
                    : null,
              ),
              if (thread != null && thread.hasPinnedMessage)
                PinnedMessageBanner(
                  text: thread.pinnedMessageText,
                  onUnpin: _handleUnpinBanner,
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: StreamBuilder<ChatPreference>(
                      stream: _prefStream,
                      builder: (context, prefSnapshot) {
                        final preference =
                            prefSnapshot.data ?? ChatPreference.empty;

                        return StreamBuilder<List<ChatMessage>>(
                          stream: _messagesStream,
                          builder: (context, msgSnapshot) {
                            if (msgSnapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !msgSnapshot.hasData) {
                              return Center(
                                child: CircularProgressIndicator(color: accent),
                              );
                            }

                            final allMessages =
                                msgSnapshot.data ?? const <ChatMessage>[];
                            final visibleServerMessages = allMessages
                                .where(
                                  (m) =>
                                      preference.isMessageVisible(m.createdAt) &&
                                      !m.isDeletedFor(_currentUid),
                                )
                                .toList();

                            _markIncomingReadIfNeeded(visibleServerMessages);

                            return ListenableBuilder(
                              listenable: _attachments.messageListRevision,
                              builder: (context, _) {
                                final messages = _attachments.mergeMessages(
                                  visibleServerMessages,
                                );

                                if (messages.isEmpty) {
                                  return _buildEmptyState(
                                    palette,
                                    thread,
                                    accent,
                                  );
                                }

                                return ListView.builder(
                                  controller: _scrollController,
                                  reverse: true,
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.md,
                                  ),
                                  itemCount: messages.length,
                                  itemBuilder: (context, index) {
                                    final msg = messages[index];
                                    final older = index + 1 < messages.length
                                        ? messages[index + 1]
                                        : null;
                                    final newer = index - 1 >= 0
                                        ? messages[index - 1]
                                        : null;

                                    final showDateHeader =
                                        older == null ||
                                        !isSameCalendarDay(
                                          older.createdAt,
                                          msg.createdAt,
                                        );
                                    final isFirstInGroup =
                                        showDateHeader ||
                                        older.senderId != msg.senderId;
                                    final isLastInGroup =
                                        newer == null ||
                                        !isSameCalendarDay(
                                          newer.createdAt,
                                          msg.createdAt,
                                        ) ||
                                        newer.senderId != msg.senderId;

                                    final row = GroupMessageRow(
                                      key: ValueKey(msg.id),
                                      message: msg,
                                      isMine: msg.senderId == _currentUid,
                                      isFirstInGroup: isFirstInGroup,
                                      isLastInGroup: isLastInGroup,
                                      senderName: _senderNameFor(
                                        thread,
                                        msg.senderId,
                                      ),
                                      senderPhotoUrl: _senderPhotoFor(
                                        thread,
                                        msg.senderId,
                                      ),
                                      currentUid: _currentUid,
                                      isPinned:
                                          thread?.pinnedMessageId == msg.id,
                                      onReact: (emoji) =>
                                          _handleToggleReaction(msg, emoji),
                                      onPinToggle: () =>
                                          _handlePinToggle(msg, thread),
                                      onDeleteForMe: () =>
                                          _handleDeleteForMe(msg),
                                      onDeleteForEveryone: () =>
                                          _handleDeleteForEveryone(msg),
                                      accentColor: accent,
                                      bubbleGradient: bubbleGradient,
                                      bubbleEffect: theme.effect,
                                      bubbleGradientColors:
                                          theme.gradientColors,
                                      playbackController:
                                          _attachments.playbackController,
                                      isDownloadingFile: _attachments
                                          .isDownloadingFile(msg.id),
                                      onImageTap:
                                          msg.messageType ==
                                              ChatMessageType.image
                                          ? () => showFullScreenImageViewer(
                                              context,
                                              imageUrl: msg.attachment?.url,
                                              localBytes: msg.localBytes,
                                              heroTag: msg.isPending
                                                  ? null
                                                  : 'chat_img_${msg.id}',
                                              caption: msg.text,
                                            )
                                          : null,
                                      onFileTap: (attachment) =>
                                          _attachments.openFile(
                                            messageId: msg.id,
                                            attachment: attachment,
                                          ),
                                      onLinkTap: _attachments.openLink,
                                      onRetryUpload: msg.isUploadFailed
                                          ? () => _attachments
                                                .retryPendingMessage(msg.id)
                                          : null,
                                      onAudioError: (_) =>
                                          AppSnackBar.showError(
                                            context,
                                            'Could not play voice message.',
                                          ),
                                    );

                                    if (!showDateHeader) return row;

                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        ChatDateSeparator(
                                          label: formatChatDateLabel(
                                            msg.createdAt,
                                          ),
                                        ),
                                        row,
                                      ],
                                    );
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([
                  _attachments,
                  _composerController,
                ]),
                builder: (context, _) => ChatComposerBar(
                  controller: _composerController,
                  canSend: _composerController.text.trim().isNotEmpty,
                  isEnabled: thread != null,
                  accentColor: accent,
                  onSend: _attachments.send,
                  onAttachPressed: _handleAttachPressed,
                  onStartVoiceRecord: _attachments.startVoiceRecording,
                  onCancelVoiceRecord: _attachments.cancelVoiceRecording,
                  onStopAndSendVoiceRecord:
                      _attachments.stopAndSendVoiceRecording,
                  isRecording: _attachments.isRecording,
                  recordingDuration: _attachments.recordingDuration,
                  recordingAmplitudes: _attachments.recordingAmplitudes,
                  stagedAttachment: _attachments.stagedAttachment,
                  linkPreview: _attachments.linkPreview,
                  isLoadingLinkPreview: _attachments.isLoadingLinkPreview,
                  onDismissPreview: _attachments.dismissPreview,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
