import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';
import '../../../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../../profile/models/user_profile.dart';
import '../../../services/user_discovery_service.dart';
import '../molecules/group_member_tile.dart';

class GroupAddMembersSheet extends StatefulWidget {
  const GroupAddMembersSheet({
    super.key,
    required this.existingMemberIds,
  });

  final Set<String> existingMemberIds;

  /// Returns the selected users to add, or `null` if dismissed.
  static Future<List<UserProfile>?> show(
    BuildContext context, {
    required Set<String> existingMemberIds,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<List<UserProfile>>(
      context: context,
      backgroundColor: palette.cardBg,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (_) => GroupAddMembersSheet(
        existingMemberIds: existingMemberIds,
      ),
    );
  }

  @override
  State<GroupAddMembersSheet> createState() => _GroupAddMembersSheetState();
}

class _GroupAddMembersSheetState extends State<GroupAddMembersSheet> {
  final TextEditingController _searchController = TextEditingController();
  final UserDiscoveryService _discoveryService = UserDiscoveryService();

  final List<UserProfile> _selected = [];
  Set<String> get _selectedIds => _selected.map((u) => u.uid).toSet();

  List<UserProfile> _suggested = const [];
  List<UserProfile> _results = const [];
  bool _isLoading = true;
  String _query = '';
  Timer? _debounce;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _loadSuggested();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<UserProfile> _excludeExisting(List<UserProfile> list) {
    return list
        .where((u) => !widget.existingMemberIds.contains(u.uid))
        .toList();
  }

  Future<void> _loadSuggested() async {
    try {
      final users = await _discoveryService.fetchSuggestedUsers();
      if (!mounted) return;
      setState(() {
        _suggested = _excludeExisting(users);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final seq = ++_seq;
    final cleaned = UserDiscoveryService.normalizeQuery(value);

    setState(() {
      _query = cleaned;
      if (cleaned.isEmpty) {
        _isLoading = false;
        _results = const [];
      } else {
        _isLoading = true;
      }
    });

    if (cleaned.isEmpty) return;

    _debounce = Timer(const Duration(milliseconds: 280), () async {
      try {
        final found = await _discoveryService.searchUsers(cleaned);
        if (!mounted || seq != _seq) return;
        setState(() {
          _results = _excludeExisting(found);
          _isLoading = false;
        });
      } catch (_) {
        if (!mounted || seq != _seq) return;
        setState(() => _isLoading = false);
      }
    });
  }

  void _toggle(UserProfile user) {
    setState(() {
      final idx = _selected.indexWhere((u) => u.uid == user.uid);
      if (idx >= 0) {
        _selected.removeAt(idx);
      } else {
        _selected.add(user);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final list = _query.isNotEmpty ? _results : _suggested;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.sizeOf(context).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.s12),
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
                            fontSize: 17,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      if (_selected.isNotEmpty)
                        Text(
                          '${_selected.length} selected',
                          style: AppTextStyles.caption.copyWith(
                            color: palette.link,
                            fontWeight: FontWeight.w600,
                          ),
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
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Flexible(
                  child: _isLoading
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: palette.primary,
                            ),
                          ),
                        )
                      : list.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl,
                            vertical: 40,
                          ),
                          child: Text(
                            _query.isNotEmpty
                                ? 'No matching people found.'
                                : 'Everyone available is already in this group.',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.emptySubtitle.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: list.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            thickness: 1,
                            indent: AppSpacing.lg +
                                GroupMemberTile.avatarSize +
                                AppSpacing.s12,
                            endIndent: AppSpacing.lg,
                            color: palette.cardDivider,
                          ),
                          itemBuilder: (context, index) {
                            final user = list[index];
                            return GroupMemberTile(
                              user: user,
                              isSelected: _selectedIds.contains(user.uid),
                              onTap: () => _toggle(user),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.s12,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: SizedBox(
                    height: AppSpacing.buttonHeight,
                    child: ElevatedButton(
                      onPressed: _selected.isNotEmpty
                          ? () => Navigator.of(context).pop(_selected)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primary,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: palette.searchFill,
                        disabledForegroundColor: palette.textMuted,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.buttonRadius,
                          ),
                        ),
                      ),
                      child: Text(
                        _selected.isEmpty
                            ? 'Add to Group'
                            : 'Add ${_selected.length} ${_selected.length == 1 ? 'Member' : 'Members'}',
                        style: AppTextStyles.buttonLabel.copyWith(
                          fontSize: 16,
                          color: _selected.isNotEmpty
                              ? Colors.white
                              : palette.textMuted,
                        ),
                      ),
                    ),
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
