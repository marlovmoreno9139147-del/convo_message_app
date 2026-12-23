import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/screens/qr_code_screen.dart';
import '../services/user_discovery_service.dart';
import '../widgets/new_chat_quick_actions.dart';
import '../widgets/new_chat_status_view.dart';
import '../widgets/recipient_tile.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({
    super.key,
    this.onUserSelected,
    this.onCreateGroupChat,
    this.onConvoAiTap,
  });

  final ValueChanged<UserProfile>? onUserSelected;
  final VoidCallback? onCreateGroupChat;
  final VoidCallback? onConvoAiTap;

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final UserDiscoveryService _discoveryService = UserDiscoveryService();
  final TextEditingController _searchController = TextEditingController();

  List<UserProfile> _suggestedUsers = const [];
  List<UserProfile> _searchResults = const [];

  bool _isLoadingSuggested = true;
  bool _isSearching = false;
  String? _suggestedError;
  String? _searchError;

  String _rawQuery = '';
  Timer? _searchDebounce;
  int _searchSeq = 0;

  String get _normalizedQuery => UserDiscoveryService.normalizeQuery(_rawQuery);
  bool get _isSearchMode => _normalizedQuery.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loadSuggestedUsers();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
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
        _suggestedError = 'Could not load people right now.';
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

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _runSearch(cleaned, seq);
    });
  }

  Future<void> _runSearch(String query, int seq) async {
    try {
      final users = await _discoveryService.searchUsers(query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _searchResults = users;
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
        _searchError = 'Could not search people right now.';
        _isSearching = false;
      });
    }
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchSeq++;
    _searchController.clear();
    setState(() {
      _rawQuery = '';
      _isSearching = false;
      _searchError = null;
      _searchResults = const [];
    });
  }

  void _openQrScreen({required int initialTabIndex}) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrCodeScreen(initialTabIndex: initialTabIndex),
      ),
    );
  }

  void _handleSelectUser(UserProfile user) {
    FocusScope.of(context).unfocus();
    if (widget.onUserSelected != null) {
      widget.onUserSelected!(user);
      return;
    }
    Navigator.of(context).pop(user);
  }

  void _handleCreateGroupChat() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
    widget.onCreateGroupChat?.call();
  }

  void _handleConvoAiTap() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop();
    widget.onConvoAiTap?.call();
  }

  Widget _buildSectionHeader(String label, ConvoPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Text(
        label,
        style: AppTextStyles.sectionHeader.copyWith(
          color: palette.sectionLabel,
        ),
      ),
    );
  }

  Widget _buildPeopleSection(ConvoPalette palette) {
    final isLoading = _isSearchMode ? _isSearching : _isLoadingSuggested;
    final error = _isSearchMode ? _searchError : _suggestedError;
    final users = _isSearchMode ? _searchResults : _suggestedUsers;

    if (isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl * 1.5),
        child: Center(child: CircularProgressIndicator(color: palette.primary)),
      );
    }

    if (error != null) {
      return NewChatStatusView(
        icon: Icons.cloud_off_rounded,
        title: 'Something went wrong',
        subtitle: error,
        actionLabel: 'Try again',
        onAction: _isSearchMode
            ? () {
                final seq = ++_searchSeq;
                setState(() {
                  _isSearching = true;
                  _searchError = null;
                });
                _runSearch(_normalizedQuery, seq);
              }
            : _loadSuggestedUsers,
      );
    }

    if (users.isEmpty) {
      if (_isSearchMode) {
        return NewChatStatusView(
          icon: Icons.search_off_rounded,
          title: 'No results for "${_rawQuery.trim()}"',
          subtitle: 'Check the spelling or search by @username.',
        );
      }

      return NewChatStatusView(
        icon: Icons.people_outline_rounded,
        title: 'No people found yet',
        subtitle: 'Share your QR code to connect with friends on Convo.',
        actionLabel: 'Show my QR code',
        onAction: () => _openQrScreen(initialTabIndex: 0),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < users.length; i++) ...[
          RecipientTile(
            key: ValueKey(users[i].uid),
            user: users[i],
            onTap: () => _handleSelectUser(users[i]),
          ),
          if (i < users.length - 1)
            Divider(
              height: 1,
              thickness: 1,
              indent: AppSpacing.lg + RecipientTile.avatarSize + AppSpacing.s12,
              endIndent: AppSpacing.lg,
              color: palette.cardDivider,
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'New chat'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.s12,
                        ),
                        child: AppSearchBar(
                          controller: _searchController,
                          hintText: 'Search by name or @username',
                          trailingIcon: _rawQuery.isNotEmpty
                              ? Icons.close_rounded
                              : Icons.qr_code_scanner_rounded,
                          trailingTooltip: _rawQuery.isNotEmpty
                              ? 'Clear search'
                              : 'Scan QR code',
                          onChanged: _handleSearchChanged,
                          onTrailingTap: _rawQuery.isNotEmpty
                              ? _clearSearch
                              : () => _openQrScreen(initialTabIndex: 1),
                        ),
                      ),
                      Expanded(
                        child: RefreshIndicator(
                          color: palette.primary,
                          backgroundColor: palette.cardBg,
                          onRefresh: () async {
                            if (_isSearchMode) {
                              final seq = ++_searchSeq;
                              await _runSearch(_normalizedQuery, seq);
                            } else {
                              await _loadSuggestedUsers();
                            }
                          },
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.only(
                              top: AppSpacing.xs,
                              bottom: AppSpacing.xl,
                            ),
                            children: [
                              if (!_isSearchMode) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                  ),
                                  child: NewChatQuickActions(
                                    onCreateGroupChat: _handleCreateGroupChat,
                                    onConvoAiTap: _handleConvoAiTap,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              _buildSectionHeader(
                                _isSearchMode ? 'RESULTS' : 'SUGGESTED',
                                palette,
                              ),
                              _buildPeopleSection(palette),
                            ],
                          ),
                        ),
                      ),
                    ],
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
