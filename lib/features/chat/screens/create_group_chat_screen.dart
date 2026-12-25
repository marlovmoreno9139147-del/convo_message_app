import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../profile/models/user_profile.dart';
import '../services/chat_service.dart';
import '../services/user_discovery_service.dart';
import 'group_chat_room_screen.dart';
import '../widgets/group/atoms/group_member_count_badge.dart';
import '../widgets/group/molecules/group_name_input_section.dart';
import '../widgets/group/organisms/group_contacts_list.dart';
import '../widgets/group/organisms/group_create_bottom_dock.dart';
import '../widgets/group/organisms/group_selected_members_strip.dart';

class CreateGroupChatScreen extends StatefulWidget {
  const CreateGroupChatScreen({
    super.key,
    this.onGroupCreated,
  });

  /// Invoked with the newly created Firestore `chatId` after creation succeeds.
  final ValueChanged<String>? onGroupCreated;

  @override
  State<CreateGroupChatScreen> createState() => _CreateGroupChatScreenState();
}

class _CreateGroupChatScreenState extends State<CreateGroupChatScreen> {
  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final UserDiscoveryService _discoveryService = UserDiscoveryService();
  final ChatService _chatService = ChatService();
  final ImagePicker _imagePicker = ImagePicker();

  final List<UserProfile> _selectedMembers = [];
  Set<String> get _selectedUids => _selectedMembers.map((u) => u.uid).toSet();

  List<UserProfile> _suggestedUsers = const [];
  List<UserProfile> _searchResults = const [];

  Uint8List? _groupPhotoBytes;
  bool _isLoadingSuggested = true;
  bool _isSearching = false;
  bool _isCreating = false;
  String? _suggestedError;
  String? _searchError;
  String _rawQuery = '';
  Timer? _searchDebounce;
  Timer? _presenceRefreshTimer;
  int _searchSeq = 0;

  String get _normalizedQuery => UserDiscoveryService.normalizeQuery(_rawQuery);
  bool get _isSearchMode => _normalizedQuery.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadSuggestedUsers();
    _presenceRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _presenceRefreshTimer?.cancel();
    _searchDebounce?.cancel();
    _groupNameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestedUsers() async {
    setState(() {
      _isLoadingSuggested = true;
      _suggestedError = null;
    });

    try {
      final users = await _discoveryService.fetchSuggestedUsers();
      if (!mounted) return;
      setState(() {
        _suggestedUsers = users;
        _isLoadingSuggested = false;
      });
    } on UserDiscoveryFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _suggestedError = e.message;
        _isLoadingSuggested = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _suggestedError = 'Could not load contacts right now.';
        _isLoadingSuggested = false;
      });
    }
  }

  void _handleSearchChanged(String value) {
    _searchDebounce?.cancel();
    final seq = ++_searchSeq;
    final cleaned = UserDiscoveryService.normalizeQuery(value);

    setState(() {
      _rawQuery = value;
      _searchError = null;
      if (cleaned.isEmpty) {
        _isSearching = false;
        _searchResults = const [];
      } else {
        _isSearching = true;
      }
    });

    if (cleaned.isEmpty) return;

    _searchDebounce = Timer(const Duration(milliseconds: 280), () async {
      try {
        final results = await _discoveryService.searchUsers(cleaned);
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      } on UserDiscoveryFailure catch (e) {
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _searchError = e.message;
          _isSearching = false;
        });
      } catch (_) {
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _searchError = 'Search failed. Please try again.';
          _isSearching = false;
        });
      }
    });
  }

  Future<void> _handlePickGroupPhoto() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _groupPhotoBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not pick an image right now.');
    }
  }

  void _toggleMember(UserProfile user) {
    setState(() {
      final existingIndex = _selectedMembers.indexWhere(
        (m) => m.uid == user.uid,
      );
      if (existingIndex >= 0) {
        _selectedMembers.removeAt(existingIndex);
      } else {
        _selectedMembers.add(user);
      }
    });
  }

  void _removeMember(UserProfile user) {
    setState(() {
      _selectedMembers.removeWhere((m) => m.uid == user.uid);
    });
  }

  Future<void> _handleCreateGroup() async {
    if (_selectedMembers.length < 2 || _isCreating) return;
    FocusScope.of(context).unfocus();

    setState(() => _isCreating = true);
    try {
      final chatId = await _chatService.createGroupChat(
        members: _selectedMembers,
        groupName: _groupNameController.text.trim(),
      );
      if (!mounted) return;

      final label = _groupNameController.text.trim().isNotEmpty
          ? _groupNameController.text.trim()
          : 'Group chat';
      AppSnackBar.showSuccess(context, '$label created!');

      if (widget.onGroupCreated != null) {
        widget.onGroupCreated!(chatId);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => GroupChatRoomScreen(chatId: chatId),
          ),
        );
      }
    } on ChatFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not create group chat.');
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeUsers = _isSearchMode ? _searchResults : _suggestedUsers;
    final activeLoading = _isSearchMode ? _isSearching : _isLoadingSuggested;
    final activeError = _isSearchMode ? _searchError : _suggestedError;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'New Group Chat'),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.md),
                    GroupNameInputSection(
                      controller: _groupNameController,
                      groupPhotoBytes: _groupPhotoBytes,
                      onPickPhoto: _handlePickGroupPhoto,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Add members',
                              style: AppTextStyles.settingsTitle.copyWith(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                          GroupMemberCountBadge(
                            count: _selectedMembers.length,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: AppSearchBar(
                        controller: _searchController,
                        hintText: 'Search by name or @username',
                        onChanged: _handleSearchChanged,
                      ),
                    ),
                    GroupSelectedMembersStrip(
                      selectedMembers: _selectedMembers,
                      onRemoveMember: _removeMember,
                    ),
                    Expanded(
                      child: GroupContactsList(
                        sectionTitle: _isSearchMode
                            ? 'SEARCH RESULTS'
                            : 'SUGGESTED CONTACTS',
                        users: activeUsers,
                        selectedUids: _selectedUids,
                        onToggleUser: _toggleMember,
                        isLoading: activeLoading,
                        errorMessage: activeError,
                        onRetry: _isSearchMode
                            ? () => _handleSearchChanged(_rawQuery)
                            : _loadSuggestedUsers,
                        emptyTitle: _isSearchMode
                            ? 'No matching people'
                            : 'No contacts yet',
                        emptySubtitle: _isSearchMode
                            ? 'Try searching a different name or @username.'
                            : 'People you can add to groups will appear here.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: GroupCreateBottomDock(
                selectedCount: _selectedMembers.length,
                isCreating: _isCreating,
                onCreatePressed: _handleCreateGroup,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
