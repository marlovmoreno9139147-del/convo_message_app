import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../core/utils/presence_utils.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_status_dot.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/widgets/profile_section_card.dart';
import '../models/chat_preference.dart';
import '../models/chat_theme_option.dart';
import '../models/chat_thread.dart';
import '../services/chat_service.dart';
import '../widgets/chat_theme_picker_sheet.dart';
import '../widgets/group/organisms/group_add_members_sheet.dart';
import '../widgets/media/chat_media_section.dart';
import 'chat_room_screen.dart';
import 'chat_search_screen.dart';

class GroupChatInfoScreen extends StatefulWidget {
  const GroupChatInfoScreen({
    super.key,
    required this.chatId,
    this.initialThread,
  });

  final String chatId;
  final ChatThread? initialThread;

  @override
  State<GroupChatInfoScreen> createState() => _GroupChatInfoScreenState();
}

class _GroupChatInfoScreenState extends State<GroupChatInfoScreen> {
  final ChatService _chatService = ChatService();
  final ProfileService _profileService = ProfileService();
  final ImagePicker _imagePicker = ImagePicker();

  late final Stream<ChatThread?> _threadStream;
  late final Stream<ChatPreference> _prefStream;

  final Map<String, UserProfile> _liveProfiles = {};
  final Map<String, StreamSubscription<UserProfile?>> _profileSubs = {};
  String _trackedMemberKey = '';
  Timer? _presenceRefreshTimer;

  String? _currentUid;
  bool _isMutating = false;
  bool _isUploadingPhoto = false;
  bool? _pendingMuted;
  bool? _pendingPinned;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _threadStream = _chatService.streamChatThread(widget.chatId);
    _prefStream = _chatService.streamChatPreference(widget.chatId);

    if (widget.initialThread != null) {
      _syncMemberSubscriptions(widget.initialThread!.participantIds);
    }

    _presenceRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _presenceRefreshTimer?.cancel();
    for (final sub in _profileSubs.values) {
      sub.cancel();
    }
    _profileSubs.clear();
    super.dispose();
  }

  void _syncMemberSubscriptions(List<String> memberIds) {
    final sorted = memberIds.toSet().toList()..sort();
    final key = sorted.join(',');
    if (key == _trackedMemberKey) return;
    _trackedMemberKey = key;

    final targetSet = sorted.toSet();
    final removed = _profileSubs.keys
        .where((uid) => !targetSet.contains(uid))
        .toList();
    for (final uid in removed) {
      _profileSubs.remove(uid)?.cancel();
      _liveProfiles.remove(uid);
    }

    for (final uid in targetSet) {
      if (_profileSubs.containsKey(uid)) continue;
      _profileSubs[uid] = _profileService.streamProfile(uid).listen(
        (profile) {
          if (!mounted || profile == null) return;
          setState(() => _liveProfiles[uid] = profile);
        },
        onError: (_) {},
      );
    }
  }

  int _activeCount(ChatThread thread) {
    var count = 0;
    for (final uid in thread.participantIds) {
      if (uid == _currentUid) continue;
      final profile = _liveProfiles[uid];
      if (profile != null && profile.isVisibleOnline) count++;
    }
    return count;
  }

  List<String> _sortedMemberIds(ChatThread thread, String currentUid) {
    final ids = thread.participantIds.toList();
    ids.sort((a, b) {
      if (a == currentUid) return -1;
      if (b == currentUid) return 1;

      final aAdmin = thread.adminIds.contains(a);
      final bAdmin = thread.adminIds.contains(b);
      if (aAdmin != bAdmin) return aAdmin ? -1 : 1;

      final aOnline = _liveProfiles[a]?.isVisibleOnline ?? false;
      final bOnline = _liveProfiles[b]?.isVisibleOnline ?? false;
      if (aOnline != bOnline) return aOnline ? -1 : 1;

      final aName = _liveProfiles[a]?.displayName ??
          thread.participantInfo[a]?.displayName ??
          '';
      final bName = _liveProfiles[b]?.displayName ??
          thread.participantInfo[b]?.displayName ??
          '';
      return aName.toLowerCase().compareTo(bName.toLowerCase());
    });
    return ids;
  }

  Future<void> _handleGroupPhotoOptions(ChatThread thread) async {
    if (_isMutating || _isUploadingPhoto) return;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: context.palette.cardBorder),
      ),
      builder: (sheetContext) {
        final palette = sheetContext.palette;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.s12,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.cardBorder,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  thread.hasGroupPhoto
                      ? 'Edit group photo'
                      : 'Add group photo',
                  style: AppTextStyles.settingsTitle.copyWith(
                    fontSize: 17,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _GroupActionTile(
                  icon: Icons.photo_library_outlined,
                  title: 'Choose from gallery',
                  subtitle: 'Pick an image from your device',
                  onTap: () => Navigator.of(sheetContext).pop('gallery'),
                ),
                _GroupActionTile(
                  icon: Icons.photo_camera_outlined,
                  title: 'Take a photo',
                  subtitle: 'Capture a new group image',
                  onTap: () => Navigator.of(sheetContext).pop('camera'),
                ),
                if (thread.hasGroupPhoto)
                  _GroupActionTile(
                    icon: Icons.delete_outline_rounded,
                    iconColor: palette.dangerText,
                    titleColor: palette.dangerText,
                    title: 'Remove group photo',
                    subtitle: 'Revert to the default group icon',
                    onTap: () => Navigator.of(sheetContext).pop('remove'),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (action == null || !mounted) return;

    if (action == 'remove') {
      setState(() => _isUploadingPhoto = true);
      try {
        await _chatService.removeGroupPhoto(widget.chatId);
        if (!mounted) return;
        AppSnackBar.showSuccess(context, 'Group photo removed.');
      } on ChatFailure catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(context, e.message);
      } catch (_) {
        if (!mounted) return;
        AppSnackBar.showError(context, 'Could not remove group photo.');
      } finally {
        if (mounted) setState(() => _isUploadingPhoto = false);
      }
      return;
    }

    final source =
        action == 'camera' ? ImageSource.camera : ImageSource.gallery;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      final ext = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';
      final safeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';

      setState(() => _isUploadingPhoto = true);
      await _chatService.uploadAndSetGroupPhoto(
        chatId: widget.chatId,
        bytes: bytes,
        extension: safeExt,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Group photo updated.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update group photo.');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _handleRenameGroup(ChatThread thread) async {
    if (_isMutating) return;

    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _RenameGroupDialog(
        initialName: thread.displayTitle(_currentUid ?? ''),
      ),
    );

    if (newName == null ||
        newName.trim().isEmpty ||
        newName.trim() == thread.groupName.trim() ||
        !mounted) {
      return;
    }

    setState(() => _isMutating = true);
    try {
      await _chatService.updateGroupName(
        chatId: widget.chatId,
        groupName: newName,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Group name updated.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not rename group.');
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _handleChangeTheme(ChatThread thread) async {
    if (_isMutating) return;

    final selectedId = await ChatThemePickerSheet.show(
      context,
      initialThemeId: thread.themeId,
      peerName: thread.displayTitle(_currentUid ?? ''),
    );
    if (selectedId == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await _chatService.setChatTheme(
        chatId: widget.chatId,
        themeId: selectedId,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Group chat theme updated.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not update theme.');
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _handleAddMembers(ChatThread thread) async {
    if (_isMutating) return;

    final picked = await GroupAddMembersSheet.show(
      context,
      existingMemberIds: thread.participantIds.toSet(),
    );
    if (picked == null || picked.isEmpty || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await _chatService.addGroupMembers(
        chatId: widget.chatId,
        newMembers: picked,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'Added ${picked.length} ${picked.length == 1 ? 'member' : 'members'}.',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not add members.');
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  void _handleSearchMessages(ChatThread thread, ChatThemeOption theme) {
    final title = thread.displayTitle(_currentUid ?? '');
    final groupSummary = UserProfile(
      uid: widget.chatId,
      displayName: title,
      username: '',
      email: '',
      photoUrl: thread.groupPhotoUrl,
      bio: '',
      isOnline: false,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatSearchScreen(
          chatId: widget.chatId,
          peer: groupSummary,
          peerDisplayName: title,
          theme: theme,
        ),
      ),
    );
  }

  Future<void> _handleToggleMute(bool nextMuted) async {
    if (_isMutating || _pendingMuted != null) return;
    setState(() => _pendingMuted = nextMuted);
    try {
      await _chatService.setChatMuted(
        chatId: widget.chatId,
        isMuted: nextMuted,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        nextMuted
            ? 'Group notifications muted.'
            : 'Group notifications unmuted.',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _pendingMuted = null);
    }
  }

  Future<void> _handleTogglePin(bool nextPinned) async {
    if (_isMutating || _pendingPinned != null) return;
    setState(() => _pendingPinned = nextPinned);
    try {
      await _chatService.setChatPinned(
        chatId: widget.chatId,
        isPinned: nextPinned,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        nextPinned ? 'Group chat pinned.' : 'Group chat unpinned.',
      );
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _pendingPinned = null);
    }
  }

  Future<void> _handleMarkUnread() async {
    if (_isMutating) return;
    setState(() => _isMutating = true);
    try {
      await _chatService.setChatMarkedUnread(
        chatId: widget.chatId,
        isMarkedUnread: true,
      );
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Group marked as unread.');
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _handleLeaveGroup(ChatThread thread) async {
    if (_isMutating) return;
    final confirmed = await _showConfirmDialog(
      title: 'Leave ${thread.displayTitle(_currentUid ?? '')}?',
      message:
          'You will stop receiving messages from this group unless someone adds you back.',
      confirmLabel: 'Leave',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await _chatService.leaveGroupChat(widget.chatId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'You left the group.');
      Navigator.of(context).pop(true);
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not leave group.');
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _handleDeleteChat(ChatThread thread) async {
    if (_isMutating) return;
    final confirmed = await _showConfirmDialog(
      title: 'Delete ${thread.displayTitle(_currentUid ?? '')}?',
      message:
          'This hides the group from your chat list only. You remain a member and it will reappear on a new message.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await _chatService.hideChatForMe(widget.chatId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Group removed from your chat list.');
      Navigator.of(context).pop(true);
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _handleMemberAction({
    required String memberUid,
    required String memberName,
    required bool isTargetAdmin,
    required String action,
  }) async {
    if (_isMutating) return;

    if (action == 'message') {
      final profile =
          _liveProfiles[memberUid] ??
          await _chatService.fetchUserProfile(memberUid);
      if (!mounted) return;
      if (profile == null) {
        AppSnackBar.showError(context, 'Could not load this member.');
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ChatRoomScreen(peer: profile)),
      );
      return;
    }

    if (action == 'admin') {
      setState(() => _isMutating = true);
      try {
        await _chatService.toggleGroupAdmin(
          chatId: widget.chatId,
          memberUid: memberUid,
          makeAdmin: !isTargetAdmin,
        );
        if (!mounted) return;
        AppSnackBar.showSuccess(
          context,
          !isTargetAdmin
              ? '$memberName is now an admin.'
              : 'Removed admin from $memberName.',
        );
      } on ChatFailure catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(context, e.message);
      } finally {
        if (mounted) setState(() => _isMutating = false);
      }
      return;
    }

    if (action == 'remove') {
      final confirmed = await _showConfirmDialog(
        title: 'Remove $memberName?',
        message: 'They will no longer be part of this group chat.',
        confirmLabel: 'Remove',
        isDestructive: true,
      );
      if (!confirmed || !mounted) return;

      setState(() => _isMutating = true);
      try {
        await _chatService.removeGroupMember(
          chatId: widget.chatId,
          memberUid: memberUid,
        );
        if (!mounted) return;
        AppSnackBar.showSuccess(context, '$memberName removed from group.');
      } on ChatFailure catch (e) {
        if (!mounted) return;
        AppSnackBar.showError(context, e.message);
      } finally {
        if (mounted) setState(() => _isMutating = false);
      }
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
                  color: isDestructive ? palette.dangerText : palette.primary,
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

  Widget _buildQuickAction({
    required ConvoPalette palette,
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? accentColor,
  }) {
    final color = onTap == null
        ? palette.textMuted
        : (accentColor ?? palette.textPrimary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 72,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.cardBorder),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11.5,
                  color: onTap == null
                      ? palette.textMuted
                      : palette.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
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

        if (threadSnapshot.hasError ||
            (threadSnapshot.connectionState == ConnectionState.active &&
                thread == null)) {
          return Scaffold(
            backgroundColor: palette.background,
            body: Column(
              children: [
                const AppTopBar(title: 'Group Info'),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: 42,
                            color: palette.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Text(
                            'Group unavailable',
                            style: AppTextStyles.emptyTitle.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'You may have been removed or this group no longer exists.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.emptySubtitle.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (thread == null) {
          return Scaffold(
            backgroundColor: palette.background,
            body: Column(
              children: [
                const AppTopBar(title: 'Group Info'),
                Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: palette.primary),
                  ),
                ),
              ],
            ),
          );
        }

        _syncMemberSubscriptions(thread.participantIds);
        final currentUid = _currentUid ?? '';
        final isMeAdmin = thread.adminIds.contains(currentUid);
        final theme = thread.theme;
        final accent = theme.resolveAccent(palette);
        final title = thread.displayTitle(currentUid);
        final active = _activeCount(thread);
        final sortedMembers = _sortedMemberIds(thread, currentUid);
        final memberSubtitle = active > 0
            ? '${thread.participantIds.length} members · $active active'
            : '${thread.participantIds.length} members';

        return StreamBuilder<ChatPreference>(
          stream: _prefStream,
          builder: (context, prefSnapshot) {
            final pref = prefSnapshot.data ?? ChatPreference.empty;
            final isMuted = _pendingMuted ?? pref.isMuted;
            final isPinned = _pendingPinned ?? pref.isPinned;

            return Scaffold(
              backgroundColor: palette.background,
              body: Column(
                children: [
                  const AppTopBar(title: 'Group Info'),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.xxl,
                          ),
                          children: [
                            // Hero header
                            Column(
                              children: [
                                GestureDetector(
                                  onTap: _isUploadingPhoto
                                      ? null
                                      : () => _handleGroupPhotoOptions(thread),
                                  behavior: HitTestBehavior.opaque,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      if (thread.hasGroupPhoto)
                                        AppAvatar(
                                          size: AppSpacing.avatarXl,
                                          imageUrl: thread.groupPhotoUrl,
                                        )
                                      else
                                        Container(
                                          width: AppSpacing.avatarXl,
                                          height: AppSpacing.avatarXl,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: accent.withValues(
                                              alpha: context.isDarkMode
                                                  ? 0.20
                                                  : 0.14,
                                            ),
                                            border: Border.all(
                                              color: accent.withValues(
                                                alpha: 0.35,
                                              ),
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.groups_rounded,
                                            size: 52,
                                            color: accent,
                                          ),
                                        ),
                                      if (_isUploadingPhoto)
                                        Positioned.fill(
                                          child: Container(
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.black.withValues(
                                                alpha: 0.45,
                                              ),
                                            ),
                                            child: const SizedBox(
                                              width: 26,
                                              height: 26,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Positioned(
                                        right: 2,
                                        bottom: 2,
                                        child: Container(
                                          width: 34,
                                          height: 34,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: palette.primary,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: palette.background,
                                              width: 2.5,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.profileName.copyWith(
                                    color: palette.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  memberSubtitle,
                                  style: AppTextStyles.profileHandle.copyWith(
                                    color: active > 0
                                        ? palette.success
                                        : palette.sectionLabel,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildQuickAction(
                                      palette: palette,
                                      icon: Icons.edit_outlined,
                                      label: 'Name',
                                      onTap: _isMutating
                                          ? null
                                          : () => _handleRenameGroup(thread),
                                    ),
                                    _buildQuickAction(
                                      palette: palette,
                                      icon: Icons.person_add_alt_1_outlined,
                                      label: 'Add',
                                      onTap: _isMutating
                                          ? null
                                          : () => _handleAddMembers(thread),
                                    ),
                                    _buildQuickAction(
                                      palette: palette,
                                      icon: Icons.search_rounded,
                                      label: 'Search',
                                      onTap: () =>
                                          _handleSearchMessages(thread, theme),
                                    ),
                                    _buildQuickAction(
                                      palette: palette,
                                      icon: isMuted
                                          ? Icons.notifications_off_outlined
                                          : Icons.notifications_none_rounded,
                                      label: isMuted ? 'Unmute' : 'Mute',
                                      accentColor: isMuted
                                          ? palette.primary
                                          : palette.textPrimary,
                                      onTap: _isMutating
                                          ? null
                                          : () => _handleToggleMute(!isMuted),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Media sent container (Images, Docs, Links)
                            ChatMediaSection(
                              chatId: widget.chatId,
                              preference: pref,
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Customization card
                            ProfileSectionCard(
                              title: 'Customization',
                              children: [
                                _GroupActionTile(
                                  icon: Icons.photo_camera_outlined,
                                  title: thread.hasGroupPhoto
                                      ? 'Edit group photo'
                                      : 'Add group photo',
                                  subtitle: thread.hasGroupPhoto
                                      ? 'Change or remove group image'
                                      : 'Upload an image for this group',
                                  onTap: _isUploadingPhoto
                                      ? null
                                      : () => _handleGroupPhotoOptions(thread),
                                ),
                                _GroupActionTile(
                                  icon: Icons.edit_outlined,
                                  title: 'Group name',
                                  subtitle: title,
                                  onTap: _isMutating
                                      ? null
                                      : () => _handleRenameGroup(thread),
                                ),
                                _GroupActionTile(
                                  icon: Icons.palette_outlined,
                                  title: 'Chat theme',
                                  subtitle: theme.isAnimated
                                      ? '${theme.label} · Moving effect'
                                      : theme.label,
                                  trailing: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: theme.resolveSwatchGradient(
                                        palette,
                                      ),
                                      border: Border.all(
                                        color: palette.cardBorder,
                                      ),
                                    ),
                                  ),
                                  onTap: _isMutating
                                      ? null
                                      : () => _handleChangeTheme(thread),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Members card
                            ProfileSectionCard(
                              title: 'Members (${thread.participantIds.length})',
                              children: [
                                _GroupActionTile(
                                  icon: Icons.person_add_alt_1_outlined,
                                  iconColor: palette.primary,
                                  title: 'Add members',
                                  subtitle: 'Invite more people to this group',
                                  onTap: _isMutating
                                      ? null
                                      : () => _handleAddMembers(thread),
                                ),
                                for (final uid in sortedMembers)
                                  _buildMemberRow(
                                    palette: palette,
                                    thread: thread,
                                    uid: uid,
                                    currentUid: currentUid,
                                    isMeAdmin: isMeAdmin,
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Preferences card
                            ProfileSectionCard(
                              title: 'Preferences',
                              children: [
                                _GroupActionTile(
                                  icon: isMuted
                                      ? Icons.notifications_off_outlined
                                      : Icons.notifications_none_rounded,
                                  title: 'Mute notifications',
                                  subtitle: 'Silence alerts for this group',
                                  onTap: () => _handleToggleMute(!isMuted),
                                  trailing: Switch.adaptive(
                                    value: isMuted,
                                    activeThumbColor: palette.primary,
                                    onChanged: _handleToggleMute,
                                  ),
                                ),
                                _GroupActionTile(
                                  icon: Icons.push_pin_outlined,
                                  title: 'Pin group chat',
                                  subtitle: 'Keep at the top of your inbox',
                                  onTap: () => _handleTogglePin(!isPinned),
                                  trailing: Switch.adaptive(
                                    value: isPinned,
                                    activeThumbColor: palette.primary,
                                    onChanged: _handleTogglePin,
                                  ),
                                ),
                                _GroupActionTile(
                                  icon: Icons.mark_chat_unread_outlined,
                                  title: 'Mark as unread',
                                  subtitle: 'Highlight in your chat list',
                                  onTap: _isMutating ? null : _handleMarkUnread,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Actions card
                            ProfileSectionCard(
                              title: 'Actions',
                              children: [
                                _GroupActionTile(
                                  icon: Icons.logout_rounded,
                                  iconColor: palette.dangerText,
                                  titleColor: palette.dangerText,
                                  title: 'Leave group',
                                  subtitle:
                                      'Exit and stop receiving new messages',
                                  onTap: _isMutating
                                      ? null
                                      : () => _handleLeaveGroup(thread),
                                ),
                                _GroupActionTile(
                                  icon: Icons.delete_outline_rounded,
                                  iconColor: palette.dangerText,
                                  titleColor: palette.dangerText,
                                  title: 'Delete conversation',
                                  subtitle: 'Remove from your chat list only',
                                  onTap: _isMutating
                                      ? null
                                      : () => _handleDeleteChat(thread),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMemberRow({
    required ConvoPalette palette,
    required ChatThread thread,
    required String uid,
    required String currentUid,
    required bool isMeAdmin,
  }) {
    final live = _liveProfiles[uid];
    final info = thread.participantInfo[uid];
    final isMe = uid == currentUid;
    final isAdmin = thread.adminIds.contains(uid);
    final name = live?.displayName.trim().isNotEmpty == true
        ? live!.displayName
        : (info?.displayName ?? 'Convo User');
    final photoUrl = live != null
        ? (live.hasPhoto ? live.photoUrl : null)
        : (info?.hasPhoto == true ? info!.photoUrl : null);
    final isOnline = live != null && live.isVisibleOnline;
    final subtitle = isMe
        ? 'You'
        : (live != null
              ? formatActiveStatus(
                  isOnline: live.isOnline,
                  showOnlineStatus: live.privacy.showOnlineStatus,
                  lastSeen: live.lastSeen,
                  fallback: info?.username.isNotEmpty == true
                      ? '@${info!.username}'
                      : 'Member',
                )
              : 'Member');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      child: Row(
        children: [
          AppAvatar(
            size: 40,
            imageUrl: photoUrl,
            badge: isOnline
                ? AppStatusDot(size: 11, ringColor: palette.cardBg)
                : null,
            badgeRight: 0,
            badgeBottom: 0,
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsTitle.copyWith(
                    fontSize: 14.5,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTextStyles.settingsSubtitle.copyWith(
                    color: isOnline ? palette.success : palette.sectionLabel,
                  ),
                ),
              ],
            ),
          ),
          if (isAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: palette.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                'Admin',
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: palette.primary,
                ),
              ),
            ),
          if (!isMe)
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: palette.chevron,
              ),
              color: palette.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: palette.cardBorder),
              ),
              onSelected: (action) => _handleMemberAction(
                memberUid: uid,
                memberName: name,
                isTargetAdmin: isAdmin,
                action: action,
              ),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'message',
                  child: Text(
                    'Message directly',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (isMeAdmin) ...[
                  PopupMenuItem(
                    value: 'admin',
                    child: Text(
                      isAdmin ? 'Remove admin' : 'Make admin',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text(
                      'Remove from group',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: palette.dangerText,
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _GroupActionTile extends StatelessWidget {
  const _GroupActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 13,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: (iconColor ?? palette.textSecondary).withValues(
                alpha: context.isDarkMode ? 0.12 : 0.08,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 19,
              color: iconColor ?? palette.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsTitle.copyWith(
                    fontSize: 15,
                    color: titleColor ?? palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsSubtitle.copyWith(
                    color: palette.sectionLabel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          trailing ??
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: palette.chevron,
              ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

class _RenameGroupDialog extends StatefulWidget {
  const _RenameGroupDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameGroupDialog> createState() => _RenameGroupDialogState();
}

class _RenameGroupDialogState extends State<_RenameGroupDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AlertDialog(
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(color: palette.cardBorder),
      ),
      title: Text(
        'Rename group',
        style: AppTextStyles.settingsTitle.copyWith(
          color: palette.textPrimary,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: ChatService.maxGroupNameLength,
        style: AppTextStyles.inputText.copyWith(color: palette.textPrimary),
        decoration: InputDecoration(
          counterText: '',
          hintText: 'Enter group name',
          hintStyle: AppTextStyles.inputHint.copyWith(color: palette.textMuted),
          filled: true,
          fillColor: palette.inputFill,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
            borderSide: BorderSide(color: palette.inputBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
            borderSide: BorderSide(color: palette.primary, width: 1.4),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(_controller.text.trim()),
          child: Text(
            'Save',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
