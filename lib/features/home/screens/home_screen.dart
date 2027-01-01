import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_circle_fab.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../auth/services/auth_service.dart';
import '../../chat/models/chat_preference.dart';
import '../../chat/models/chat_thread.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../chat/screens/create_group_chat_screen.dart';
import '../../chat/screens/group_chat_room_screen.dart';
import '../../chat/screens/new_chat_screen.dart';
import '../../convo_ai/models/ai_message.dart';
import '../../convo_ai/screens/convo_ai_screen.dart';
import '../../convo_ai/services/convo_ai_history_store.dart';
import '../../convo_ai/widgets/molecules/convo_ai_home_tile.dart';
import '../../chat/services/chat_service.dart';
import '../../friends/models/friend_entry.dart';
import '../../friends/screens/create_story_screen.dart';
import '../../friends/screens/friends_screen.dart';
import '../../friends/services/friends_service.dart';
import '../../friends/widgets/friend_time_formatter.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/screens/profile_screen.dart';
import '../../profile/screens/qr_code_screen.dart';
import '../../profile/services/profile_service.dart';
import '../models/chat_filter.dart';
import '../models/online_user.dart';
import '../widgets/chat_creation_menu.dart';
import '../widgets/chat_tile_actions_popup.dart';
import '../widgets/filter_chips_row.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_header.dart';
import '../widgets/stories_strip.dart';

const List<String> _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatChatListTime(DateTime? dateTime) {
  if (dateTime == null) return '';

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dateTime.year, dateTime.month, dateTime.day);
  final diffDays = today.difference(target).inDays;

  if (diffDays == 0) {
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    final hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }
  if (diffDays == 1) return 'Yesterday';
  if (dateTime.year == now.year) {
    return '${_shortMonths[dateTime.month - 1]} ${dateTime.day}';
  }

  final yy = (dateTime.year % 100).toString().padLeft(2, '0');
  return '${dateTime.month}/${dateTime.day}/$yy';
}

typedef ChatTileLongPressCallback = void Function({
  required UserProfile? livePeer,
  required String displayName,
  required String? photoUrl,
  required String previewText,
  required bool isUnread,
  required Rect? anchorRect,
});

class HomeChatTile extends StatefulWidget {
  static const double avatarSize = 48;

  const HomeChatTile({
    super.key,
    required this.thread,
    required this.currentUid,
    required this.preference,
    required this.profileService,
    required this.onTap,
    required this.onLongPress,
    this.isOpening = false,
  });

  final ChatThread thread;
  final String currentUid;
  final ChatPreference preference;
  final ProfileService profileService;
  final ValueChanged<UserProfile?> onTap;
  final ChatTileLongPressCallback onLongPress;
  final bool isOpening;

  @override
  State<HomeChatTile> createState() => _HomeChatTileState();
}

class _HomeChatTileState extends State<HomeChatTile> {
  String? _peerUid;
  Stream<UserProfile?>? _peerProfileStream;

  @override
  void initState() {
    super.initState();
    _syncPeerStream();
  }

  @override
  void didUpdateWidget(covariant HomeChatTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextPeerUid = widget.thread.otherParticipantUid(widget.currentUid);
    if (nextPeerUid != _peerUid ||
        oldWidget.profileService != widget.profileService) {
      _syncPeerStream();
    }
  }

  void _syncPeerStream() {
    _peerUid = widget.thread.otherParticipantUid(widget.currentUid);
    _peerProfileStream = _peerUid != null
        ? widget.profileService.streamProfile(_peerUid!)
        : null;
  }

  String _buildPreviewText({
    required ChatThread thread,
    required String currentUid,
    required bool isIncomingRequest,
    required bool isOutgoingRequest,
  }) {
    if (thread.requestStatus == ChatRequestStatus.declined) {
      return thread.isDeclinedBy(currentUid)
          ? 'You declined this message request'
          : 'Message request declined';
    }

    if (thread.lastMessageText.isEmpty) {
      return 'Say hi to start chatting';
    }

    final sentByMe = thread.lastMessageSenderId == currentUid;
    if (isOutgoingRequest || (sentByMe && !isIncomingRequest)) {
      return 'You: ${thread.lastMessageText}';
    }
    if (thread.isGroup && thread.lastMessageSenderId.isNotEmpty) {
      final senderName =
          thread.participantInfo[thread.lastMessageSenderId]?.displayName
              .trim() ??
          '';
      if (senderName.isNotEmpty) {
        final first = senderName.split(RegExp(r'\s+')).first;
        return '$first: ${thread.lastMessageText}';
      }
    }
    return thread.lastMessageText;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final thread = widget.thread;
    final currentUid = widget.currentUid;
    final pref = widget.preference;
    final fallbackInfo = thread.peerInfo(currentUid);

    return StreamBuilder<UserProfile?>(
      stream: _peerProfileStream,
      builder: (context, snapshot) {
        final livePeer = snapshot.data;
        final isGroup = thread.isGroup;
        final fallbackName = fallbackInfo?.displayName.trim() ?? '';
        final displayName = isGroup
            ? thread.displayTitle(currentUid)
            : (livePeer?.displayName.trim().isNotEmpty == true
                  ? livePeer!.displayName
                  : (fallbackName.isNotEmpty ? fallbackName : 'Convo User'));
        final photoUrl = isGroup
            ? (thread.hasGroupPhoto ? thread.groupPhotoUrl : null)
            : (livePeer != null
                  ? (livePeer.hasPhoto ? livePeer.photoUrl : null)
                  : (fallbackInfo?.hasPhoto == true
                        ? fallbackInfo!.photoUrl
                        : null));
        final showOnline = !isGroup && livePeer != null && livePeer.isVisibleOnline;

        final unreadCount = thread.unreadCountFor(currentUid);
        final isIncomingRequest = thread.isIncomingRequest(currentUid);
        final isOutgoingRequest = thread.isOutgoingRequest(currentUid);
        final isDeclined = thread.requestStatus == ChatRequestStatus.declined;
        final isUnread = unreadCount > 0 || pref.isMarkedUnread;
        final isHighlighted = (isUnread || isIncomingRequest) && !isDeclined;

        final badgeColor = pref.isMuted ? palette.textMuted : palette.primary;
        final timeLabel = _formatChatListTime(
          thread.lastMessageAt ?? thread.updatedAt,
        );
        final preview = _buildPreviewText(
          thread: thread,
          currentUid: currentUid,
          isIncomingRequest: isIncomingRequest,
          isOutgoingRequest: isOutgoingRequest,
        );

        return Builder(
          builder: (tileContext) => InkWell(
            onTap: () => widget.onTap(livePeer),
            onLongPress: () {
              final box = tileContext.findRenderObject() as RenderBox?;
              final rect = box != null
                  ? box.localToGlobal(Offset.zero) & box.size
                  : null;
              widget.onLongPress(
                livePeer: livePeer,
                displayName: displayName,
                photoUrl: photoUrl,
                previewText: preview,
                isUnread: isUnread,
                anchorRect: rect,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 10,
              ),
              child: Row(
                children: [
                  if (isGroup && photoUrl == null)
                    Container(
                      width: HomeChatTile.avatarSize,
                      height: HomeChatTile.avatarSize,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.primary.withValues(
                          alpha: context.isDarkMode ? 0.20 : 0.14,
                        ),
                      ),
                      child: Icon(
                        Icons.groups_rounded,
                        size: 24,
                        color: palette.primary,
                      ),
                    )
                  else
                    AppAvatar(
                      size: HomeChatTile.avatarSize,
                      imageUrl: photoUrl,
                      badge: showOnline
                          ? AppStatusDot(ringColor: palette.background)
                          : null,
                      badgeRight: 0,
                      badgeBottom: 0,
                    ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.chatTitle.copyWith(
                                        color: palette.textPrimary,
                                        fontWeight: isHighlighted
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (pref.isMuted) ...[
                                    const SizedBox(width: 5),
                                    Icon(
                                      Icons.notifications_off_outlined,
                                      size: 14,
                                      color: palette.textMuted,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (pref.isPinned && !isIncomingRequest) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.push_pin_rounded,
                                size: 13,
                                color: palette.textMuted,
                              ),
                            ],
                            if (timeLabel.isNotEmpty) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                timeLabel,
                                style: AppTextStyles.chatSubtitle.copyWith(
                                  fontSize: 11.5,
                                  color: isHighlighted && !pref.isMuted
                                      ? palette.primary
                                      : palette.textMuted,
                                  fontWeight: isHighlighted
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.chatSubtitle.copyWith(
                                  color: isDeclined
                                      ? palette.textMuted
                                      : isHighlighted
                                      ? palette.textPrimary
                                      : palette.sectionLabel,
                                  fontWeight: isHighlighted
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  fontStyle: isDeclined
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                            ),
                            if (widget.isOpening) ...[
                              const SizedBox(width: AppSpacing.sm),
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: palette.primary,
                                ),
                              ),
                            ] else ...[
                              if (isIncomingRequest) ...[
                                const SizedBox(width: AppSpacing.sm),
                                _StatusPill(
                                  label: 'Request',
                                  backgroundColor: palette.primary.withValues(
                                    alpha: 0.16,
                                  ),
                                  textColor: palette.primary,
                                ),
                              ] else if (isOutgoingRequest) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Icon(
                                  Icons.hourglass_top_rounded,
                                  size: 14,
                                  color: palette.textMuted,
                                ),
                              ],
                              if (unreadCount > 0 && !isDeclined) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 20,
                                    minHeight: 20,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: badgeColor,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    unreadCount > 99 ? '99+' : '$unreadCount',
                                    style: AppTextStyles.chatSubtitle.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.1,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ] else if (pref.isMarkedUnread &&
                                  !isDeclined) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: badgeColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: AppTextStyles.chatSubtitle.copyWith(
          color: textColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          height: 1.2,
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  final ChatService _chatService = ChatService();
  final FriendsService _friendsService = FriendsService();
  final TextEditingController _searchController = TextEditingController();

  late final AnimationController _createMenuController;
  late final CurvedAnimation _scrimOpacity;
  late final CurvedAnimation _fabRotationCurve;
  late final Animation<double> _fabRotation;

  User? _currentUser;
  Stream<UserProfile?>? _profileStream;
  Stream<List<ChatThread>>? _chatsStream;
  Stream<Set<String>>? _blockedUidsStream;
  Stream<Map<String, ChatPreference>>? _chatPrefsStream;
  StreamSubscription<List<FriendEntry>>? _friendsSub;
  StreamSubscription<Map<String, FriendPresence>>? _presenceSub;
  StreamSubscription<Set<String>>? _blockedForPresenceSub;
  Timer? _presenceRefreshTimer;

  String _trackedPresenceKey = '';
  List<FriendEntry> _friendsList = const [];
  Map<String, FriendPresence> _presenceMap = const {};
  Set<String> _blockedUidsForOnline = const {};

  ChatFilter _selectedFilter = ChatFilter.all;
  int _selectedNavIndex = 0;
  final Set<int> _loadedTabs = {0};
  String _searchQuery = '';
  bool _isCreateMenuOpen = false;
  String? _openingChatId;
  String? _lastDebugKey;

  List<OnlineUser> get _onlineUsers {
    final items = <OnlineUser>[];
    for (final friend in _friendsList) {
      if (_blockedUidsForOnline.contains(friend.uid)) continue;
      final presence = _presenceMap[friend.uid];
      if (presence == null || !presence.isVisibleOnline) continue;

      final fullName = presence.displayName.trim().isNotEmpty
          ? presence.displayName
          : friend.displayName;
      final photoUrl = presence.hasPhoto
          ? presence.photoUrl
          : (friend.hasPhoto ? friend.photoUrl : null);

      items.add(
        OnlineUser(
          uid: friend.uid,
          displayName: firstNameOf(fullName),
          photoUrl: photoUrl,
        ),
      );
    }
    items.sort(
      (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
    return items;
  }

  void _syncPresenceListener(List<FriendEntry> friends) {
    _friendsList = friends;
    final sortedIds = friends.map((f) => f.uid).toSet().toList()..sort();
    final key = sortedIds.join(',');
    if (key == _trackedPresenceKey) {
      if (mounted) setState(() {});
      return;
    }

    _trackedPresenceKey = key;
    _presenceSub?.cancel();

    if (sortedIds.isEmpty) {
      if (mounted) {
        setState(() => _presenceMap = const <String, FriendPresence>{});
      }
      return;
    }

    _presenceSub = _friendsService.streamProfilesMap(sortedIds).listen(
      (map) {
        if (!mounted) return;
        setState(() => _presenceMap = map);
      },
      onError: (_) {
        // Keep last known map on transient stream errors.
      },
    );
  }

  void _cancelPresenceStreams() {
    _friendsSub?.cancel();
    _friendsSub = null;
    _presenceSub?.cancel();
    _presenceSub = null;
    _blockedForPresenceSub?.cancel();
    _blockedForPresenceSub = null;
    _trackedPresenceKey = '';
    _friendsList = const [];
    _presenceMap = const {};
    _blockedUidsForOnline = const {};
  }

  void _ensureStreams() {
    final user = _authService.currentUser;
    if (user == null) {
      _currentUser = null;
      _profileStream = null;
      _chatsStream = null;
      _blockedUidsStream = null;
      _chatPrefsStream = null;
      _cancelPresenceStreams();
      return;
    }

    if (_currentUser?.uid != user.uid ||
        _profileStream == null ||
        _chatsStream == null ||
        _blockedUidsStream == null ||
        _chatPrefsStream == null) {
      _cancelPresenceStreams();
      _currentUser = user;
      unawaited(ConvoAiHistoryStore.instance.load(user.uid));
      _profileStream = _profileService.streamProfile(user.uid);
      _chatsStream = _chatService.streamUserChats();
      _blockedUidsStream = _chatService.streamBlockedUids();
      _chatPrefsStream = _chatService.streamChatPreferences();
      _blockedForPresenceSub = _blockedUidsStream!.listen(
        (blocked) {
          if (!mounted) return;
          setState(() => _blockedUidsForOnline = blocked);
        },
        onError: (_) {},
      );
      _friendsSub = _friendsService.streamFriends().listen(
        _syncPresenceListener,
        onError: (_) {},
      );
    }
  }

  void _retryChats() {
    final user = _authService.currentUser;
    if (user == null) return;
    _lastDebugKey = null;
    setState(() {
      _currentUser = user;
      _chatsStream = _chatService.streamUserChats();
      _blockedUidsStream = _chatService.streamBlockedUids();
      _chatPrefsStream = _chatService.streamChatPreferences();
    });
  }

  @override
  void initState() {
    super.initState();
    _ensureStreams();
    _presenceRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });

    _createMenuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _scrimOpacity = CurvedAnimation(
      parent: _createMenuController,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    _fabRotationCurve = CurvedAnimation(
      parent: _createMenuController,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
    // 0.125 turns = 45° (rotates "+" smoothly into "×")
    _fabRotation = Tween<double>(
      begin: 0.0,
      end: 0.125,
    ).animate(_fabRotationCurve);
  }

  @override
  void dispose() {
    _presenceRefreshTimer?.cancel();
    _cancelPresenceStreams();
    _scrimOpacity.dispose();
    _fabRotationCurve.dispose();
    _createMenuController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<ChatThread> _filterThreads(
    List<ChatThread> threads, {
    required String currentUid,
    required Set<String> blockedUids,
    required Map<String, ChatPreference> prefs,
  }) {
    final query = _searchQuery.trim().toLowerCase();
    return threads.where((thread) {
      final pref = prefs[thread.chatId] ?? ChatPreference.empty;
      if (pref.isHiddenFor(thread)) return false;

      final peerUid = thread.otherParticipantUid(currentUid);
      if (peerUid != null && blockedUids.contains(peerUid)) return false;

      final matchesFilter = switch (_selectedFilter) {
        ChatFilter.all => true,
        ChatFilter.unread =>
          thread.unreadCountFor(currentUid) > 0 ||
              pref.isMarkedUnread ||
              thread.isIncomingRequest(currentUid),
        ChatFilter.groupChats => thread.isGroup,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      if (thread.isGroup) {
        final groupMatch = thread.groupName.toLowerCase().contains(query);
        final messageMatch = thread.lastMessageText.toLowerCase().contains(
          query,
        );
        return groupMatch || messageMatch;
      }
      final peerInfo = thread.peerInfo(currentUid);
      final nameMatch =
          peerInfo?.displayName.toLowerCase().contains(query) ?? false;
      final usernameMatch =
          peerInfo?.username.toLowerCase().contains(query) ?? false;
      final messageMatch = thread.lastMessageText.toLowerCase().contains(query);
      return nameMatch || usernameMatch || messageMatch;
    }).toList();
  }

  String get _emptyTitle {
    if (_searchQuery.trim().isNotEmpty) return 'No matching chats';
    return switch (_selectedFilter) {
      ChatFilter.all => 'No conversations yet',
      ChatFilter.unread => 'No unread messages',
      ChatFilter.groupChats => 'No group chats yet',
    };
  }

  String get _emptySubtitle {
    if (_searchQuery.trim().isNotEmpty) {
      return 'Try a different name, @username, or keyword.';
    }
    return switch (_selectedFilter) {
      ChatFilter.all => 'Tap + to start a conversation',
      ChatFilter.unread => "You're all caught up.",
      ChatFilter.groupChats => 'Tap + to create a group chat',
    };
  }

  void _selectNavTab(int index) {
    _closeCreateMenu();
    if (index == _selectedNavIndex) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedNavIndex = index;
      _loadedTabs.add(index);
    });
  }

  void _handleProfileTap() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  void _handleQrScanTap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const QrCodeScreen(initialTabIndex: 1),
      ),
    );
  }

  Future<void> _handleOnlineUserTap(OnlineUser user) async {
    try {
      final profile = await _profileService
          .streamProfile(user.uid)
          .first
          .timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (profile == null) {
        AppSnackBar.showError(context, 'This profile is no longer available.');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ChatRoomScreen(peer: profile)),
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not open chat right now.');
    }
  }

  void _handleCreateStory() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CreateStoryScreen()));
  }

  void _toggleCreateMenu() {
    setState(() => _isCreateMenuOpen = !_isCreateMenuOpen);
    if (_isCreateMenuOpen) {
      _createMenuController.forward();
    } else {
      _createMenuController.reverse();
    }
  }

  void _closeCreateMenu() {
    if (!_isCreateMenuOpen) return;
    setState(() => _isCreateMenuOpen = false);
    _createMenuController.reverse();
  }

  void _handleConvoAiTap() {
    _closeCreateMenu();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ConvoAiScreen(),
      ),
    );
  }

  void _handleCreateGroupChatTap() {
    _closeCreateMenu();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CreateGroupChatScreen(),
      ),
    );
  }

  void _handleNewChatTap() {
    _closeCreateMenu();
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => NewChatScreen(
          onCreateGroupChat: _handleCreateGroupChatTap,
          onConvoAiTap: _handleConvoAiTap,
          onUserSelected: (user) {
            navigator.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => ChatRoomScreen(peer: user),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleOpenChat(ChatThread thread, UserProfile? livePeer) async {
    final currentUid = _currentUser?.uid;
    if (currentUid == null || _openingChatId != null) return;

    if (thread.isGroup) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GroupChatRoomScreen(
            chatId: thread.chatId,
            initialThread: thread,
          ),
        ),
      );
      return;
    }

    final peerUid = thread.otherParticipantUid(currentUid);
    if (peerUid == null) {
      AppSnackBar.showError(context, 'Could not open this conversation.');
      return;
    }

    UserProfile? resolvedPeer = livePeer;
    if (resolvedPeer == null) {
      setState(() => _openingChatId = thread.chatId);
      try {
        resolvedPeer = await _chatService.fetchUserProfile(peerUid);
      } on ChatFailure catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(context, e.message);
        return;
      } finally {
        if (mounted) setState(() => _openingChatId = null);
      }
    }

    if (!mounted) return;
    if (resolvedPeer == null) {
      AppSnackBar.showError(context, 'This account is no longer available.');
      return;
    }

    final peer = resolvedPeer;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ChatRoomScreen(peer: peer, initialChatId: thread.chatId),
      ),
    );
  }

  Future<void> _handleTileLongPress({
    required ChatThread thread,
    required ChatPreference preference,
    required UserProfile? livePeer,
    required String displayName,
    required String? photoUrl,
    required String previewText,
    required bool isUnread,
    required Rect? anchorRect,
  }) async {
    final currentUid = _currentUser?.uid;
    if (currentUid == null) return;

    final action = await showChatTileActionsPopup(
      context: context,
      thread: thread,
      currentUid: currentUid,
      preference: preference,
      displayName: displayName,
      photoUrl: photoUrl,
      previewText: previewText,
      isUnread: isUnread,
      anchorRect: anchorRect,
    );

    if (!mounted || action == null) return;

    try {
      switch (action) {
        case ChatTileAction.acceptRequest:
          await _chatService.acceptMessageRequest(thread.chatId);
          if (!mounted) return;
          AppSnackBar.showSuccess(
            context,
            'Message request from $displayName accepted.',
          );
        case ChatTileAction.declineRequest:
          await _chatService.declineMessageRequest(thread.chatId);
          if (!mounted) return;
          AppSnackBar.showSuccess(context, 'Message request declined.');
        case ChatTileAction.togglePin:
          final nextPinned = !preference.isPinned;
          await _chatService.setChatPinned(
            chatId: thread.chatId,
            isPinned: nextPinned,
          );
          if (!mounted) return;
          AppSnackBar.showSuccess(
            context,
            nextPinned ? 'Chat pinned.' : 'Chat unpinned.',
          );
        case ChatTileAction.toggleMute:
          final nextMuted = !preference.isMuted;
          await _chatService.setChatMuted(
            chatId: thread.chatId,
            isMuted: nextMuted,
          );
          if (!mounted) return;
          AppSnackBar.showSuccess(
            context,
            nextMuted ? 'Notifications muted.' : 'Notifications unmuted.',
          );
        case ChatTileAction.toggleUnread:
          await _chatService.setChatMarkedUnread(
            chatId: thread.chatId,
            isMarkedUnread: !isUnread,
          );
        case ChatTileAction.deleteChat:
          await _confirmAndDeleteChat(thread.chatId, displayName);
        case ChatTileAction.blockUser:
          await _confirmAndBlockPeer(
            thread: thread,
            currentUid: currentUid,
            livePeer: livePeer,
            displayName: displayName,
          );
      }
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update conversation.');
    }
  }

  Future<void> _confirmAndDeleteChat(String chatId, String displayName) async {
    final confirmed = await _showConfirmDialog(
      title: 'Delete chat with $displayName?',
      message: 'This removes the conversation from your chat list only. It will reappear if a new message is sent.',
      confirmLabel: 'Delete',
    );
    if (confirmed != true || !mounted) return;

    await _chatService.hideChatForMe(chatId);
    if (!mounted) return;
    AppSnackBar.showSuccess(context, 'Chat removed from your list.');
  }

  Future<void> _confirmAndBlockPeer({
    required ChatThread thread,
    required String currentUid,
    required UserProfile? livePeer,
    required String displayName,
  }) async {
    final peerUid = thread.otherParticipantUid(currentUid);
    if (peerUid == null) return;

    final confirmed = await _showConfirmDialog(
      title: 'Block $displayName?',
      message: 'They will no longer appear in your chats or search results. You can unblock them later in Privacy settings.',
      confirmLabel: 'Block',
    );
    if (confirmed != true || !mounted) return;

    final peer = livePeer ?? await _chatService.fetchUserProfile(peerUid);
    if (!mounted) return;
    if (peer == null) {
      AppSnackBar.showError(context, 'Could not load this profile to block.');
      return;
    }

    await _chatService.blockAndDeclineRequest(
      chatId: thread.chatId,
      peer: peer,
    );
    if (!mounted) return;
    AppSnackBar.showSuccess(context, '${peer.displayName} has been blocked.');
  }

  Future<bool?> _showConfirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
  }) {
    return showDialog<bool>(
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
                confirmLabel,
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
  }

  Widget _buildSectionLabel(String text, ConvoPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: AppTextStyles.sectionHeader.copyWith(
          color: palette.sectionLabel,
        ),
      ),
    );
  }

  Widget _buildChatsDivider(ConvoPalette palette) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: AppSpacing.lg + HomeChatTile.avatarSize + AppSpacing.s12,
      endIndent: AppSpacing.lg,
      color: palette.cardDivider,
    );
  }

  Widget _buildChatRow({
    required ChatThread thread,
    required String currentUid,
    required ChatPreference preference,
  }) {
    return HomeChatTile(
      key: ValueKey(thread.chatId),
      thread: thread,
      currentUid: currentUid,
      preference: preference,
      profileService: _profileService,
      isOpening: _openingChatId == thread.chatId,
      onTap: (peer) => _handleOpenChat(thread, peer),
      onLongPress:
          ({
            required livePeer,
            required displayName,
            required photoUrl,
            required previewText,
            required isUnread,
            required anchorRect,
          }) => _handleTileLongPress(
            thread: thread,
            preference: preference,
            livePeer: livePeer,
            displayName: displayName,
            photoUrl: photoUrl,
            previewText: previewText,
            isUnread: isUnread,
            anchorRect: anchorRect,
          ),
    );
  }

  Widget _buildChatsArea(ConvoPalette palette) {
    final currentUid = _currentUser?.uid;
    final chatsStream = _chatsStream;
    if (currentUid == null || chatsStream == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 96),
        child: Center(
          child: Text(
            'Sign in to view your conversations.',
            style: AppTextStyles.emptySubtitle.copyWith(
              color: palette.textMuted,
            ),
          ),
        ),
      );
    }

    return StreamBuilder<Set<String>>(
      stream: _blockedUidsStream,
      builder: (context, blockedSnapshot) {
        if (blockedSnapshot.hasError) {
          debugPrint(
            'Home blockedUsers stream error: ${blockedSnapshot.error}',
          );
        }
        final blockedUids = blockedSnapshot.data ?? const <String>{};

        return StreamBuilder<Map<String, ChatPreference>>(
          stream: _chatPrefsStream,
          builder: (context, prefsSnapshot) {
            if (prefsSnapshot.hasError) {
              debugPrint(
                'Home chatPreferences stream error: ${prefsSnapshot.error}',
              );
            }
            final prefs =
                prefsSnapshot.data ?? const <String, ChatPreference>{};

            return StreamBuilder<List<ChatThread>>(
              stream: chatsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 96),
                    child: Center(
                      child: CircularProgressIndicator(color: palette.primary),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  final errText = '${snapshot.error}';
                  debugPrint('Home chats stream error: $errText');
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      96,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 40,
                            color: palette.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Text(
                            'Could not load conversations',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.emptyTitle.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            errText,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.emptySubtitle.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextButton(
                            onPressed: _retryChats,
                            child: Text(
                              'Try again',
                              style: AppTextStyles.chatTitle.copyWith(
                                color: palette.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final rawThreads = snapshot.data ?? const <ChatThread>[];
                final filtered = _filterThreads(
                  rawThreads,
                  currentUid: currentUid,
                  blockedUids: blockedUids,
                  prefs: prefs,
                );

                final debugKey =
                    '$currentUid|${rawThreads.length}|${filtered.length}|'
                    '${blockedUids.length}|$_selectedFilter|$_searchQuery';
                if (debugKey != _lastDebugKey) {
                  _lastDebugKey = debugKey;
                  debugPrint(
                    'Home chats: uid=$currentUid raw=${rawThreads.length} '
                    'filtered=${filtered.length} blocked=${blockedUids.length} '
                    'filter=$_selectedFilter query="$_searchQuery"',
                  );
                }

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 96),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _searchQuery.trim().isNotEmpty
                                ? Icons.search_off_rounded
                                : Icons.chat_bubble_outline_rounded,
                            size: 40,
                            color: palette.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Text(
                            _emptyTitle,
                            style: AppTextStyles.emptyTitle.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _emptySubtitle,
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

                final requests = filtered
                    .where((t) => t.isIncomingRequest(currentUid))
                    .toList();
                final regularChats =
                    filtered
                        .where((t) => !t.isIncomingRequest(currentUid))
                        .toList()
                      ..sort((a, b) {
                        final aPinned =
                            (prefs[a.chatId] ?? ChatPreference.empty).isPinned;
                        final bPinned =
                            (prefs[b.chatId] ?? ChatPreference.empty).isPinned;
                        if (aPinned != bPinned) return aPinned ? -1 : 1;
                        return 0;
                      });

                return ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(
                    bottom: 100 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  children: [
                    if (requests.isNotEmpty) ...[
                      _buildSectionLabel(
                        'MESSAGE REQUESTS (${requests.length})',
                        palette,
                      ),
                      for (int i = 0; i < requests.length; i++) ...[
                        _buildChatRow(
                          thread: requests[i],
                          currentUid: currentUid,
                          preference:
                              prefs[requests[i].chatId] ?? ChatPreference.empty,
                        ),
                        if (i < requests.length - 1)
                          _buildChatsDivider(palette),
                      ],
                      if (regularChats.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _buildSectionLabel('CHATS', palette),
                      ],
                    ],
                    for (int i = 0; i < regularChats.length; i++) ...[
                      _buildChatRow(
                        thread: regularChats[i],
                        currentUid: currentUid,
                        preference:
                            prefs[regularChats[i].chatId] ??
                            ChatPreference.empty,
                      ),
                      if (i < regularChats.length - 1)
                        _buildChatsDivider(palette),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildChatsTab(ConvoPalette palette) {
    return StreamBuilder<UserProfile?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        final profile = snapshot.data;
        final photoUrl = profile != null
            ? (profile.hasPhoto ? profile.photoUrl : null)
            : _currentUser?.photoURL;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: HomeHeader(
                profilePhotoUrl: photoUrl,
                onProfileTap: _handleProfileTap,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppSearchBar(
                controller: _searchController,
                hintText: 'Search people',
                trailingIcon: Icons.qr_code_scanner_rounded,
                trailingTooltip: 'Scan QR code',
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                onTrailingTap: _handleQrScanTap,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            StoriesStrip(
              currentUserPhotoUrl: photoUrl,
              onlineUsers: _onlineUsers,
              onCreateStory: _handleCreateStory,
              onUserTap: _handleOnlineUserTap,
            ),
            const SizedBox(height: AppSpacing.sm),
            FilterChipsRow(
              selectedFilter: _selectedFilter,
              onFilterSelected: (filter) {
                setState(() => _selectedFilter = filter);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_currentUser != null)
              ValueListenableBuilder<List<AiMessage>>(
                valueListenable: ConvoAiHistoryStore.instance.listenableFor(
                  _currentUser!.uid,
                ),
                builder: (context, messages, _) {
                  if (messages.isEmpty) return const SizedBox.shrink();
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConvoAiHomeTile(
                        currentUid: _currentUser!.uid,
                        timeFormatter: _formatChatListTime,
                        onTap: _handleConvoAiTap,
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent:
                            AppSpacing.lg +
                            ConvoAiHomeTile.avatarSize +
                            AppSpacing.s12,
                        endIndent: AppSpacing.lg,
                        color: palette.cardDivider,
                      ),
                    ],
                  );
                },
              ),
            Expanded(child: _buildChatsArea(palette)),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _ensureStreams();
    final palette = context.palette;

    return PopScope(
      canPop: !_isCreateMenuOpen && _selectedNavIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isCreateMenuOpen) {
          _closeCreateMenu();
        } else if (_selectedNavIndex != 0) {
          setState(() => _selectedNavIndex = 0);
        }
      },
      child: Scaffold(
        backgroundColor: palette.background,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Stack(
                children: [
                  IndexedStack(
                    index: _selectedNavIndex,
                    children: [
                      _buildChatsTab(palette),
                      _loadedTabs.contains(1)
                          ? FriendsScreen(
                              onProfileTap: _handleProfileTap,
                              onQrTap: _handleQrScanTap,
                              onAddStoryTap: _handleCreateStory,
                              bottomNavigationClearance: 112,
                            )
                          : const SizedBox.shrink(),
                      _loadedTabs.contains(2)
                          ? NotificationsScreen(
                              onProfileTap: _handleProfileTap,
                              bottomNavigationClearance: 112,
                            )
                          : const SizedBox.shrink(),
                    ],
                  ),
                  Positioned(
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                    bottom: AppSpacing.md,
                    child: HomeBottomBar(
                      selectedIndex: _selectedNavIndex,
                      onTabSelected: _selectNavTab,
                      onAddPressed: _toggleCreateMenu,
                    ),
                  ),
                  // Dim scrim covers both the active tab and HomeBottomBar.
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _createMenuController,
                      builder: (context, child) {
                        if (_createMenuController.isDismissed) {
                          return const SizedBox.shrink();
                        }
                        return IgnorePointer(
                          ignoring: !_isCreateMenuOpen,
                          child: FadeTransition(
                            opacity: _scrimOpacity,
                            child: child,
                          ),
                        );
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _closeCreateMenu,
                        child: ColoredBox(
                          color: Colors.black.withValues(
                            alpha: context.isDarkMode ? 0.55 : 0.30,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: AppSpacing.md,
                    bottom: AppSpacing.md + AppSpacing.fabSize + AppSpacing.md,
                    child: ChatCreationMenu(
                      animation: _createMenuController,
                      isOpen: _isCreateMenuOpen,
                      onConvoAiTap: _handleConvoAiTap,
                      onCreateGroupChatTap: _handleCreateGroupChatTap,
                      onNewChatTap: _handleNewChatTap,
                    ),
                  ),
                  Positioned(
                    right: AppSpacing.md,
                    bottom: AppSpacing.md,
                    child: AnimatedBuilder(
                      animation: _createMenuController,
                      builder: (context, child) {
                        if (_createMenuController.isDismissed) {
                          return const SizedBox.shrink();
                        }
                        return child!;
                      },
                      child: AppCircleFab(
                        icon: Icons.add_rounded,
                        iconTurns: _fabRotation,
                        tooltip: _isCreateMenuOpen ? 'Close' : 'Create chat',
                        onPressed: _toggleCreateMenu,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
