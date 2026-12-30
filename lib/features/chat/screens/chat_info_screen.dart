import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../core/utils/presence_utils.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../friends/models/friend_entry.dart';
import '../../friends/services/friends_service.dart';
import '../../profile/models/support_ticket.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/screens/report_problem_screen.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/widgets/privacy_switch_tile.dart';
import '../../profile/widgets/profile_section_card.dart';
import '../../profile/widgets/profile_settings_tile.dart';
import '../models/chat_preference.dart';
import '../models/chat_theme_option.dart';
import '../models/chat_thread.dart';
import '../services/chat_service.dart';
import '../widgets/chat_nicknames_sheet.dart';
import '../widgets/chat_theme_picker_sheet.dart';
import '../widgets/media/chat_media_section.dart';
import 'chat_search_screen.dart';

/// Full-frame conversation details screen pushed from `ChatRoomScreen`.
///
/// Pops with `true` if the signed-in user deletes (hides) the chat so the
/// caller can return to the previous inbox/discovery screen.
class ChatInfoScreen extends StatefulWidget {
  const ChatInfoScreen({super.key, required this.chatId, required this.peer});

  final String chatId;
  final UserProfile peer;

  @override
  State<ChatInfoScreen> createState() => _ChatInfoScreenState();
}

class _ChatInfoScreenState extends State<ChatInfoScreen> {
  final ChatService _chatService = ChatService();
  final FriendsService _friendsService = FriendsService();
  final ProfileService _profileService = ProfileService();

  late final String? _currentUid;
  late final Stream<UserProfile?> _peerProfileStream;
  late final Stream<ChatThread?> _chatThreadStream;
  late final Stream<ChatPreference> _chatPrefStream;
  late final Stream<bool> _isBlockedStream;
  late final Stream<FriendRelationship> _friendRelationshipStream;

  bool? _pendingMuted;
  bool? _pendingPinned;
  bool _isMutatingAction = false;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _peerProfileStream = _profileService.streamProfile(widget.peer.uid);
    _chatThreadStream = _chatService.streamChatThread(widget.chatId);
    _chatPrefStream = _chatService.streamChatPreference(widget.chatId);
    _isBlockedStream = _chatService.streamIsPeerBlocked(widget.peer.uid);
    _friendRelationshipStream = _friendsService.streamFriendRelationship(
      widget.peer.uid,
    );
  }

  void _openSearch(
    UserProfile peer, {
    required String? peerNickname,
    required ChatThemeOption theme,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatSearchScreen(
          chatId: widget.chatId,
          peer: peer,
          peerDisplayName: peerNickname,
          theme: theme,
        ),
      ),
    );
  }

  Future<void> _openThemePicker({
    required ChatThemeOption currentTheme,
    required String peerDisplayName,
  }) async {
    final pickedId = await ChatThemePickerSheet.show(
      context,
      initialThemeId: currentTheme.id,
      peerName: peerDisplayName,
    );
    if (pickedId == null || pickedId == currentTheme.id || !mounted) return;

    try {
      await _chatService.setChatTheme(chatId: widget.chatId, themeId: pickedId);
      if (!mounted) return;
      final applied = ChatThemeOption.fromId(pickedId);
      AppSnackBar.showSuccess(context, 'Theme changed to ${applied.label}.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update chat theme.');
    }
  }

  void _openNicknames({
    required UserProfile peer,
    required ChatThread? thread,
  }) {
    final uid = _currentUid;
    if (uid == null) return;

    final user = FirebaseAuth.instance.currentUser;
    final myInfo = thread?.participantInfo[uid];
    final authName = user?.displayName?.trim() ?? '';
    final emailPrefix = user?.email?.split('@').first.trim() ?? '';
    final myName = (myInfo?.displayName.trim().isNotEmpty == true)
        ? myInfo!.displayName
        : (authName.isNotEmpty
              ? authName
              : (emailPrefix.isNotEmpty ? emailPrefix : 'You'));
    final myPhoto = (myInfo?.hasPhoto == true)
        ? myInfo!.photoUrl
        : user?.photoURL;

    ChatNicknamesSheet.show(
      context,
      chatId: widget.chatId,
      peer: peer,
      currentUid: uid,
      currentUserName: myName,
      currentUserPhotoUrl: myPhoto,
      onSaveNickname: (targetUid, nickname) => _chatService.setChatNickname(
        chatId: widget.chatId,
        targetUid: targetUid,
        nickname: nickname,
      ),
    );
  }

  void _openReport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const ReportProblemScreen(initialCategory: SupportCategory.privacy),
      ),
    );
  }

  Future<void> _copyHandle(UserProfile peer) async {
    if (peer.username.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: peer.handle));
    if (!mounted) return;
    AppSnackBar.showSuccess(context, 'Username copied to clipboard.');
  }

  Future<void> _handleToggleMuted(bool nextMuted) async {
    if (_pendingMuted != null || _isMutatingAction) return;
    setState(() => _pendingMuted = nextMuted);
    try {
      await _chatService.setChatMuted(
        chatId: widget.chatId,
        isMuted: nextMuted,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        nextMuted ? 'Notifications muted.' : 'Notifications unmuted.',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update mute setting.');
    } finally {
      if (mounted) setState(() => _pendingMuted = null);
    }
  }

  Future<void> _handleTogglePinned(bool nextPinned) async {
    if (_pendingPinned != null || _isMutatingAction) return;
    setState(() => _pendingPinned = nextPinned);
    try {
      await _chatService.setChatPinned(
        chatId: widget.chatId,
        isPinned: nextPinned,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        nextPinned ? 'Chat pinned.' : 'Chat unpinned.',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update pin setting.');
    } finally {
      if (mounted) setState(() => _pendingPinned = null);
    }
  }

  Future<void> _handleMarkUnread() async {
    if (_isMutatingAction) return;
    setState(() => _isMutatingAction = true);
    try {
      await _chatService.setChatMarkedUnread(
        chatId: widget.chatId,
        isMarkedUnread: true,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Chat marked as unread.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not mark chat as unread.');
    } finally {
      if (mounted) setState(() => _isMutatingAction = false);
    }
  }

  Future<void> _handleToggleBlock(UserProfile peer, bool isBlocked) async {
    if (_isMutatingAction) return;

    final confirmed = await _showConfirmDialog(
      title: isBlocked
          ? 'Unblock ${peer.displayName}?'
          : 'Block ${peer.displayName}?',
      message: isBlocked
          ? 'They will be able to find you and send you messages again.'
          : 'They will no longer appear in your chats or search results. You can unblock them later in Privacy settings.',
      confirmLabel: isBlocked ? 'Unblock' : 'Block',
      isDestructive: !isBlocked,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutatingAction = true);
    try {
      if (isBlocked) {
        await _profileService.unblockUser(peer.uid);
        if (!mounted) return;
        AppSnackBar.showSuccess(
          context,
          '${peer.displayName} has been unblocked.',
        );
      } else {
        await _chatService.blockAndDeclineRequest(
          chatId: widget.chatId,
          peer: peer,
        );
        if (!mounted) return;
        AppSnackBar.showSuccess(
          context,
          '${peer.displayName} has been blocked.',
        );
      }
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(
        context,
        isBlocked ? 'Could not unblock user.' : 'Could not block user.',
      );
    } finally {
      if (mounted) setState(() => _isMutatingAction = false);
    }
  }

  Future<void> _handleDeleteChat(String displayName) async {
    if (_isMutatingAction) return;

    final confirmed = await _showConfirmDialog(
      title: 'Delete chat with $displayName?',
      message: 'This removes the conversation from your chat list only. It will reappear if a new message is sent.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutatingAction = true);
    try {
      await _chatService.hideChatForMe(widget.chatId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Chat removed from your list.');
      Navigator.of(context).pop(true);
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not delete conversation.');
    } finally {
      if (mounted) setState(() => _isMutatingAction = false);
    }
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    required bool isDestructive,
  }) async {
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
            title,
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            message,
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
                confirmLabel,
                style: AppTextStyles.toggleLabel.copyWith(
                  color: isDestructive ? palette.dangerText : palette.link,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  String _nicknameSummary(ChatThread? thread, UserProfile peer) {
    final uid = _currentUid;
    final peerNick = thread?.nicknameFor(peer.uid);
    final myNick = uid != null ? thread?.nicknameFor(uid) : null;

    if (peerNick != null && myNick != null) {
      return '"$peerNick" · "$myNick"';
    }
    if (peerNick != null) {
      return '${peer.displayName} is "$peerNick"';
    }
    if (myNick != null) {
      return 'You are "$myNick"';
    }
    return 'Set nicknames for this chat';
  }

  String? _requestBannerLabel(ChatThread? thread) {
    final uid = _currentUid;
    if (thread == null || uid == null) return null;
    if (thread.isIncomingRequest(uid)) return 'Pending message request';
    if (thread.isOutgoingRequest(uid)) return 'Request sent';
    if (thread.requestStatus == ChatRequestStatus.declined) {
      return thread.isDeclinedBy(uid)
          ? 'Request declined by you'
          : 'Message request declined';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Chat info'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: StreamBuilder<UserProfile?>(
                    stream: _peerProfileStream,
                    initialData: widget.peer,
                    builder: (context, peerSnapshot) {
                      final peer = peerSnapshot.data ?? widget.peer;

                      return StreamBuilder<ChatThread?>(
                        stream: _chatThreadStream,
                        builder: (context, threadSnapshot) {
                          final thread = threadSnapshot.data;
                          final theme =
                              thread?.theme ?? ChatThemeOption.defaultTheme;
                          final peerNickname = thread?.nicknameFor(peer.uid);
                          final displayPeerName =
                              peerNickname ?? peer.displayName;
                          final statusLabel = _requestBannerLabel(thread);

                          return StreamBuilder<ChatPreference>(
                            stream: _chatPrefStream,
                            initialData: ChatPreference.empty,
                            builder: (context, prefSnapshot) {
                              final pref =
                                  prefSnapshot.data ?? ChatPreference.empty;
                              final isMuted = _pendingMuted ?? pref.isMuted;
                              final isPinned = _pendingPinned ?? pref.isPinned;

                              return StreamBuilder<bool>(
                                stream: _isBlockedStream,
                                initialData: false,
                                builder: (context, blockedSnapshot) {
                                  final isBlocked =
                                      blockedSnapshot.data ?? false;

                                  return StreamBuilder<FriendRelationship>(
                                    stream: _friendRelationshipStream,
                                    builder: (context, friendSnapshot) {
                                      final friendRelationship =
                                          friendSnapshot.data;

                                      return SingleChildScrollView(
                                        physics: const ClampingScrollPhysics(),
                                        padding: const EdgeInsets.fromLTRB(
                                          AppSpacing.lg,
                                          AppSpacing.xl,
                                          AppSpacing.lg,
                                          AppSpacing.xl,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            _PeerInfoHeader(
                                              peer: peer,
                                              nickname: peerNickname,
                                              theme: theme,
                                              isBlocked: isBlocked,
                                              friendRelationship:
                                                  friendRelationship,
                                              statusPillLabel: statusLabel,
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.lg,
                                            ),
                                            _QuickActionsRow(
                                              theme: theme,
                                              isMuted: isMuted,
                                              isPinned: isPinned,
                                              isBusy: _isMutatingAction,
                                              onSearchTap: () => _openSearch(
                                                peer,
                                                peerNickname: peerNickname,
                                                theme: theme,
                                              ),
                                              onMuteTap: () =>
                                                  _handleToggleMuted(!isMuted),
                                              onPinTap: () =>
                                                  _handleTogglePinned(
                                                    !isPinned,
                                                  ),
                                            ),
                                            if (peer.username
                                                    .trim()
                                                    .isNotEmpty ||
                                                peer.bio.trim().isNotEmpty) ...[
                                              const SizedBox(
                                                height: AppSpacing.lg,
                                              ),
                                              ProfileSectionCard(
                                                title: 'About',
                                                children: [
                                                  if (peer.username
                                                      .trim()
                                                      .isNotEmpty)
                                                    ProfileSettingsTile(
                                                      title: 'Username',
                                                      subtitle: peer.handle,
                                                      onTap: () =>
                                                          _copyHandle(peer),
                                                      trailing: Icon(
                                                        Icons.copy_rounded,
                                                        size: 19,
                                                        color: palette.chevron,
                                                      ),
                                                    ),
                                                  if (peer.bio
                                                      .trim()
                                                      .isNotEmpty)
                                                    ProfileSettingsTile(
                                                      title: 'Bio',
                                                      subtitle: peer.bio.trim(),
                                                      trailing:
                                                          const SizedBox.shrink(),
                                                    ),
                                                ],
                                              ),
                                            ],
                                            const SizedBox(
                                              height: AppSpacing.lg,
                                            ),
                                            ChatMediaSection(
                                              chatId: widget.chatId,
                                              preference: pref,
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.lg,
                                            ),
                                            ProfileSectionCard(
                                              title: 'Customization',
                                              children: [
                                                ProfileSettingsTile(
                                                  title: 'Theme',
                                                  subtitle: theme.label,
                                                  onTap: () => _openThemePicker(
                                                    currentTheme: theme,
                                                    peerDisplayName:
                                                        displayPeerName,
                                                  ),
                                                  trailing: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        width: 24,
                                                        height: 24,
                                                        decoration: BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                          gradient: theme
                                                              .resolveSwatchGradient(
                                                                palette,
                                                              ),
                                                          border: Border.all(
                                                            color: palette
                                                                .cardBorder,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        width: AppSpacing.sm,
                                                      ),
                                                      Icon(
                                                        Icons
                                                            .chevron_right_rounded,
                                                        size: 22,
                                                        color: palette.chevron,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                ProfileSettingsTile(
                                                  title: 'Nicknames',
                                                  subtitle: _nicknameSummary(
                                                    thread,
                                                    peer,
                                                  ),
                                                  onTap: () => _openNicknames(
                                                    peer: peer,
                                                    thread: thread,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.lg,
                                            ),
                                            ProfileSectionCard(
                                              title: 'Conversation',
                                              children: [
                                                ProfileSettingsTile(
                                                  title:
                                                      'Search in conversation',
                                                  subtitle: 'Find messages by keyword',
                                                  onTap: () => _openSearch(
                                                    peer,
                                                    peerNickname: peerNickname,
                                                    theme: theme,
                                                  ),
                                                ),
                                                PrivacySwitchTile(
                                                  title: 'Mute notifications',
                                                  subtitle: isMuted
                                                      ? 'Alerts are silenced for this chat'
                                                      : 'Receive alerts for new messages',
                                                  value: isMuted,
                                                  onChanged: _isMutatingAction
                                                      ? null
                                                      : _handleToggleMuted,
                                                ),
                                                PrivacySwitchTile(
                                                  title: 'Pin chat',
                                                  subtitle: isPinned
                                                      ? 'Pinned to the top of your inbox'
                                                      : 'Keep this chat at the top',
                                                  value: isPinned,
                                                  onChanged: _isMutatingAction
                                                      ? null
                                                      : _handleTogglePinned,
                                                ),
                                                ProfileSettingsTile(
                                                  title: 'Mark as unread',
                                                  subtitle: 'Show an unread badge in your inbox',
                                                  onTap: _isMutatingAction
                                                      ? null
                                                      : _handleMarkUnread,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.lg,
                                            ),
                                            ProfileSectionCard(
                                              title: 'Privacy & Support',
                                              children: [
                                                _ChatActionTile(
                                                  icon: isBlocked
                                                      ? Icons
                                                            .check_circle_outline_rounded
                                                      : Icons.block_rounded,
                                                  title: isBlocked
                                                      ? 'Unblock ${peer.displayName}'
                                                      : 'Block ${peer.displayName}',
                                                  subtitle: isBlocked
                                                      ? 'Allow messages from this person again'
                                                      : 'Stop receiving messages from this person',
                                                  isDestructive: !isBlocked,
                                                  onTap: _isMutatingAction
                                                      ? null
                                                      : () =>
                                                            _handleToggleBlock(
                                                              peer,
                                                              isBlocked,
                                                            ),
                                                ),
                                                _ChatActionTile(
                                                  icon: Icons.flag_outlined,
                                                  title: 'Report conversation',
                                                  subtitle: 'Submit a privacy or safety report',
                                                  onTap: _openReport,
                                                ),
                                                _ChatActionTile(
                                                  icon: Icons
                                                      .delete_outline_rounded,
                                                  title: 'Delete chat',
                                                  subtitle: 'Remove from your list until a new message arrives',
                                                  isDestructive: true,
                                                  onTap: _isMutatingAction
                                                      ? null
                                                      : () => _handleDeleteChat(
                                                          displayPeerName,
                                                        ),
                                                ),
                                              ],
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
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeerInfoHeader extends StatelessWidget {
  const _PeerInfoHeader({
    required this.peer,
    this.nickname,
    required this.theme,
    required this.isBlocked,
    this.friendRelationship,
    this.statusPillLabel,
  });

  final UserProfile peer;
  final String? nickname;
  final ChatThemeOption theme;
  final bool isBlocked;
  final FriendRelationship? friendRelationship;
  final String? statusPillLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final showOnline = !isBlocked && peer.isVisibleOnline;
    final hasNickname = nickname != null && nickname!.trim().isNotEmpty;
    final title = hasNickname ? nickname!.trim() : peer.displayName;
    final accent = theme.resolveAccent(palette);
    final accentFg = theme.resolveForeground(context);

    String statusText;
    Color statusColor = palette.sectionLabel;
    if (isBlocked) {
      statusText = 'Blocked';
      statusColor = palette.dangerText;
    } else if (showOnline) {
      statusText = 'Active now';
      statusColor = palette.success;
    } else if (peer.privacy.showOnlineStatus && peer.lastSeen != null) {
      statusText = formatActiveStatus(
        isOnline: peer.isOnline,
        showOnlineStatus: peer.privacy.showOnlineStatus,
        lastSeen: peer.lastSeen,
        fallback: peer.username.trim().isNotEmpty ? peer.handle : 'Convo user',
      );
    } else {
      statusText = peer.username.trim().isNotEmpty ? peer.handle : 'Convo user';
    }

    return Column(
      children: [
        AppAvatar(
          size: AppSpacing.avatarXl,
          imageUrl: peer.hasPhoto ? peer.photoUrl : null,
          badge: showOnline
              ? AppStatusDot(
                  size: 20,
                  ringWidth: 3,
                  ringColor: palette.background,
                )
              : null,
          badgeRight: 4,
          badgeBottom: 4,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.profileName.copyWith(color: palette.textPrimary),
        ),
        if (hasNickname) ...[
          const SizedBox(height: 2),
          Text(
            peer.displayName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          statusText,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.profileHandle.copyWith(color: statusColor),
        ),
        if (friendRelationship != null || statusPillLabel != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (friendRelationship != null)
                _FriendStatusTag(relationship: friendRelationship!),
              if (statusPillLabel != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: accent.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    statusPillLabel!,
                    style: AppTextStyles.captionMuted.copyWith(
                      color: accentFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FriendStatusTag extends StatelessWidget {
  const _FriendStatusTag({required this.relationship});

  final FriendRelationship relationship;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final (
      IconData icon,
      String label,
      Color bg,
      Color border,
      Color fg,
    ) = switch (relationship) {
      FriendRelationship.friends => (
        Icons.check_rounded,
        'Friends',
        palette.success.withValues(alpha: 0.14),
        palette.success.withValues(alpha: 0.35),
        palette.success,
      ),
      FriendRelationship.outgoingPending => (
        Icons.hourglass_top_rounded,
        'Friend request sent',
        palette.link.withValues(alpha: 0.12),
        palette.link.withValues(alpha: 0.35),
        palette.link,
      ),
      FriendRelationship.incomingPending => (
        Icons.person_add_alt_1_rounded,
        'Friend request pending',
        palette.link.withValues(alpha: 0.12),
        palette.link.withValues(alpha: 0.35),
        palette.link,
      ),
      FriendRelationship.none => (
        Icons.person_outline_rounded,
        'Not friends yet',
        palette.searchFill,
        palette.cardBorder,
        palette.textSecondary,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.captionMuted.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.theme,
    required this.isMuted,
    required this.isPinned,
    required this.isBusy,
    required this.onSearchTap,
    required this.onMuteTap,
    required this.onPinTap,
  });

  final ChatThemeOption theme;
  final bool isMuted;
  final bool isPinned;
  final bool isBusy;
  final VoidCallback onSearchTap;
  final VoidCallback onMuteTap;
  final VoidCallback onPinTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: _QuickActionButton(
            theme: theme,
            icon: Icons.search_rounded,
            label: 'Search',
            onTap: onSearchTap,
          ),
        ),
        Expanded(
          child: _QuickActionButton(
            theme: theme,
            icon: isMuted
                ? Icons.notifications_off_rounded
                : Icons.notifications_outlined,
            label: isMuted ? 'Unmute' : 'Mute',
            isActive: isMuted,
            onTap: isBusy ? null : onMuteTap,
          ),
        ),
        Expanded(
          child: _QuickActionButton(
            theme: theme,
            icon: isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            label: isPinned ? 'Unpin' : 'Pin',
            isActive: isPinned,
            onTap: isBusy ? null : onPinTap,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.theme,
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final ChatThemeOption theme;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = theme.resolveAccent(palette);
    final accentFg = theme.resolveForeground(context);
    final bgColor = isActive ? accent.withValues(alpha: 0.16) : palette.badgeBg;
    final fgColor = isActive ? accentFg : palette.badgeIcon;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: bgColor,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, size: 22, color: fgColor),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.toggleLabel.copyWith(
            color: isActive ? accentFg : palette.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ChatActionTile extends StatelessWidget {
  const _ChatActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final iconColor = isDestructive ? palette.dangerText : palette.textPrimary;
    final iconBg = isDestructive ? palette.dangerPressedBg : palette.searchFill;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 19, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.settingsTitle.copyWith(
                      color: isDestructive
                          ? palette.dangerText
                          : palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTextStyles.settingsSubtitle.copyWith(
                      color: palette.sectionLabel,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: isDestructive ? palette.dangerText : palette.chevron,
            ),
          ],
        ),
      ),
    );
  }
}
