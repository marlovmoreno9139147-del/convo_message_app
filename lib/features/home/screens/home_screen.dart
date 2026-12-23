import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../auth/services/auth_service.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/screens/profile_screen.dart';
import '../../profile/services/profile_service.dart';
import '../models/chat_filter.dart';
import '../models/chat_preview.dart';
import '../models/online_user.dart';
import '../widgets/chat_list_tile.dart';
import '../widgets/filter_chips_row.dart';
import '../widgets/home_bottom_bar.dart';
import '../widgets/home_header.dart';
import '../widgets/stories_strip.dart';
import '../../profile/screens/qr_code_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  final TextEditingController _searchController = TextEditingController();

  User? _currentUser;
  Stream<UserProfile?>? _profileStream;

  ChatFilter _selectedFilter = ChatFilter.all;
  int _selectedNavIndex = 0;
  String _searchQuery = '';

  // Left intentionally empty until wired to Firestore friends & presence.
  final List<OnlineUser> _onlineUsers = const [];
  final List<ChatPreview> _chats = const [];

  @override
  void initState() {
    super.initState();
    _currentUser = _authService.currentUser;
    final user = _currentUser;
    if (user != null) {
      _profileStream = _profileService.streamProfile(user.uid);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ChatPreview> get _filteredChats {
    final query = _searchQuery.trim().toLowerCase();
    return _chats.where((chat) {
      final matchesFilter = switch (_selectedFilter) {
        ChatFilter.all => true,
        ChatFilter.unread => chat.unreadCount > 0,
        ChatFilter.groupChats => chat.isGroup,
      };
      final matchesQuery =
          query.isEmpty ||
          chat.title.toLowerCase().contains(query) ||
          chat.lastMessage.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  String get _emptyTitle => switch (_selectedFilter) {
    ChatFilter.all => 'No conversations yet',
    ChatFilter.unread => 'No unread messages',
    ChatFilter.groupChats => 'No group chats yet',
  };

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

  void _handleCreateStory() {
    // TODO: Navigate to gallery-only story creation screen.
    debugPrint('Create Story tapped.');
  }

  void _handleAddPressed() {
    // TODO: Open Plus options (New Chat / Create Group / Convo AI).
    debugPrint('Add button tapped.');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final chats = _filteredChats;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Stack(
              children: [
                StreamBuilder<UserProfile?>(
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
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
                          onUserTap: (user) =>
                              debugPrint('Online user tapped: ${user.uid}'),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        FilterChipsRow(
                          selectedFilter: _selectedFilter,
                          onFilterSelected: (filter) {
                            setState(() => _selectedFilter = filter);
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Expanded(
                          child: chats.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.only(bottom: 96),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 40,
                                          color: palette.textMuted,
                                        ),
                                        const SizedBox(height: AppSpacing.s12),
                                        Text(
                                          _emptyTitle,
                                          style: AppTextStyles.emptyTitle
                                              .copyWith(
                                                color: palette.textPrimary,
                                              ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          'Tap + to start a conversation',
                                          style: AppTextStyles.emptySubtitle
                                              .copyWith(
                                                color: palette.textMuted,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.only(bottom: 100),
                                  itemCount: chats.length,
                                  itemBuilder: (context, index) {
                                    final chat = chats[index];
                                    return ChatListTile(
                                      chat: chat,
                                      onTap: () => debugPrint(
                                        'Chat tapped: ${chat.chatId}',
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                ),
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: HomeBottomBar(
                    selectedIndex: _selectedNavIndex,
                    onTabSelected: (index) {
                      setState(() => _selectedNavIndex = index);
                      // TODO: Switch between Chats, Friends, and Notifications.
                    },
                    onAddPressed: _handleAddPressed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
