import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_search_bar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../profile/models/user_profile.dart';
import '../../profile/screens/qr_code_screen.dart';
import '../../profile/widgets/scanned_profile_sheet.dart';
import '../models/friend_entry.dart';
import '../models/friend_request.dart';
import '../services/friends_service.dart';

class FindFriendsScreen extends StatefulWidget {
  const FindFriendsScreen({super.key});

  @override
  State<FindFriendsScreen> createState() => _FindFriendsScreenState();
}

class _FindFriendsScreenState extends State<FindFriendsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FriendsService _friendsService = FriendsService();
  final TextEditingController _searchController = TextEditingController();

  StreamSubscription<List<FriendEntry>>? _friendsSub;
  StreamSubscription<List<FriendRequest>>? _incomingSub;
  StreamSubscription<List<FriendRequest>>? _outgoingSub;
  StreamSubscription<Set<String>>? _blockedSub;

  Timer? _debounce;
  int _searchGeneration = 0;

  Set<String> _friendUids = const <String>{};
  Map<String, FriendRequest> _incomingByUid = const <String, FriendRequest>{};
  Map<String, FriendRequest> _outgoingByUid = const <String, FriendRequest>{};
  Set<String> _blockedUids = const <String>{};

  List<UserProfile> _results = const <UserProfile>[];
  final Set<String> _busyUids = <String>{};

  String _searchQuery = '';
  bool _isSearching = false;
  String? _searchError;

  String? get _currentUid => _auth.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _bindRelationshipStreams();
    if (_currentUid != null) {
      _runSearch('');
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _friendsSub?.cancel();
    _incomingSub?.cancel();
    _outgoingSub?.cancel();
    _blockedSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _bindRelationshipStreams() {
    if (_currentUid == null) return;

    _friendsSub = _friendsService.streamFriends().listen(
      (friends) {
        if (!mounted) return;
        setState(() {
          _friendUids = friends.map((e) => e.uid).toSet();
        });
      },
      onError: (Object error) =>
          debugPrint('FindFriends friends stream error: $error'),
    );

    _incomingSub = _friendsService.streamIncomingRequests().listen(
      (requests) {
        if (!mounted) return;
        setState(() {
          _incomingByUid = {for (final req in requests) req.fromUid: req};
        });
      },
      onError: (Object error) =>
          debugPrint('FindFriends incoming stream error: $error'),
    );

    _outgoingSub = _friendsService.streamOutgoingRequests().listen(
      (requests) {
        if (!mounted) return;
        setState(() {
          _outgoingByUid = {for (final req in requests) req.toUid: req};
        });
      },
      onError: (Object error) =>
          debugPrint('FindFriends outgoing stream error: $error'),
    );

    _blockedSub = _friendsService.streamBlockedUids().listen(
      (blocked) {
        if (!mounted) return;
        setState(() => _blockedUids = blocked);
      },
      onError: (Object error) =>
          debugPrint('FindFriends blocked stream error: $error'),
    );
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _debounce?.cancel();

    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _runSearch('');
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runSearch(trimmed);
    });
  }

  bool _isDiscoverable(Map<String, dynamic> data) {
    final privacy = data['privacy'];
    if (privacy is Map && privacy['discoverableInSearch'] is bool) {
      return privacy['discoverableInSearch'] as bool;
    }
    return true;
  }

  void _collectDocs(
    QuerySnapshot<Map<String, dynamic>> snapshot, {
    required String currentUid,
    required Map<String, UserProfile> into,
  }) {
    for (final doc in snapshot.docs) {
      if (doc.id == currentUid || into.containsKey(doc.id)) continue;
      final data = doc.data();
      if (!_isDiscoverable(data)) continue;
      try {
        into[doc.id] = UserProfile.fromFirestore(doc);
      } catch (e) {
        debugPrint('Skipped invalid user doc ${doc.id}: $e');
      }
    }
  }

  Future<void> _runSearch(String rawQuery) async {
    final currentUid = _currentUid;
    if (currentUid == null) return;

    final query = rawQuery.trim().toLowerCase();
    final isHandleOnly = query.startsWith('@');
    final handleQuery = isHandleOnly ? query.substring(1).trim() : query;
    final generation = ++_searchGeneration;

    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    try {
      final byUid = <String, UserProfile>{};

      if (query.isEmpty) {
        final snap = await _firestore.collection('users').limit(30).get();
        if (!mounted || generation != _searchGeneration) return;
        _collectDocs(snap, currentUid: currentUid, into: byUid);
      } else {
        final futures =
            <Future<QuerySnapshot<Map<String, dynamic>>>>[];

        if (!isHandleOnly && query.isNotEmpty) {
          futures.add(
            _firestore
                .collection('users')
                .where('displayNameLower', isGreaterThanOrEqualTo: query)
                .where('displayNameLower', isLessThan: '$query\uf8ff')
                .limit(20)
                .get(),
          );
        }

        if (handleQuery.isNotEmpty) {
          futures.add(
            _firestore
                .collection('users')
                .where('username', isGreaterThanOrEqualTo: handleQuery)
                .where('username', isLessThan: '$handleQuery\uf8ff')
                .limit(20)
                .get(),
          );
        }

        if (futures.isNotEmpty) {
          final snapshots = await Future.wait(futures);
          if (!mounted || generation != _searchGeneration) return;
          for (final snap in snapshots) {
            _collectDocs(snap, currentUid: currentUid, into: byUid);
          }
        }
      }

      final sorted = byUid.values.toList()
        ..sort(
          (a, b) =>
              a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
        );

      setState(() {
        _results = sorted;
        _isSearching = false;
      });
    } on FirebaseException catch (e) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _searchError = e.message ?? 'Could not search people right now.';
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _searchError = 'Could not search people right now.';
        _isSearching = false;
      });
    }
  }

  ScannedFriendStatus _statusFor(String uid) {
    if (_friendUids.contains(uid)) return ScannedFriendStatus.friends;
    if (_incomingByUid.containsKey(uid)) {
      return ScannedFriendStatus.incomingPending;
    }
    if (_outgoingByUid.containsKey(uid)) {
      return ScannedFriendStatus.outgoingPending;
    }
    return ScannedFriendStatus.none;
  }

  Future<void> _handleSendRequest(UserProfile user) async {
    if (_busyUids.contains(user.uid)) return;
    setState(() => _busyUids.add(user.uid));
    try {
      await _friendsService.sendFriendRequest(user);
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'Friend request sent to ${user.displayName}.',
      );
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not send friend request.');
    } finally {
      if (mounted) {
        setState(() => _busyUids.remove(user.uid));
      }
    }
  }

  Future<void> _handleAcceptRequest(UserProfile user) async {
    final request = _incomingByUid[user.uid];
    if (request == null || _busyUids.contains(user.uid)) return;

    setState(() => _busyUids.add(user.uid));
    try {
      await _friendsService.acceptFriendRequest(request);
      if (!mounted) return;
      AppSnackBar.showSuccess(
        context,
        'You are now friends with ${user.displayName}.',
      );
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not accept friend request.');
    } finally {
      if (mounted) {
        setState(() => _busyUids.remove(user.uid));
      }
    }
  }

  Future<void> _handleDeclineRequest(UserProfile user) async {
    final request = _incomingByUid[user.uid];
    if (request == null || _busyUids.contains(user.uid)) return;

    setState(() => _busyUids.add(user.uid));
    try {
      await _friendsService.declineFriendRequest(request);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Friend request declined.');
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not decline friend request.');
    } finally {
      if (mounted) {
        setState(() => _busyUids.remove(user.uid));
      }
    }
  }

  Future<void> _handleCancelRequest(UserProfile user) async {
    final request = _outgoingByUid[user.uid];
    if (request == null || _busyUids.contains(user.uid)) return;

    setState(() => _busyUids.add(user.uid));
    try {
      await _friendsService.cancelFriendRequest(request);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Friend request canceled.');
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not cancel friend request.');
    } finally {
      if (mounted) {
        setState(() => _busyUids.remove(user.uid));
      }
    }
  }

  void _openQrScanner() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const QrCodeScreen(initialTabIndex: 1),
      ),
    );
  }

  Future<void> _openUserSheet(UserProfile user) {
    return ScannedProfileSheet.show(
      context,
      targetUid: user.uid,
      profile: user,
      initialFriendStatus: _statusFor(user.uid),
      onAddFriendTap: () async {
        try {
          await _friendsService.sendFriendRequest(user);
          return (status: ScannedFriendStatus.outgoingPending, error: null);
        } on FriendsFailure catch (e) {
          return (status: null, error: e.message);
        } catch (_) {
          return (status: null, error: 'Could not send friend request.');
        }
      },
      onAcceptRequestTap: () async {
        final request = _incomingByUid[user.uid];
        if (request == null) {
          return (
            status: _statusFor(user.uid),
            error: 'This friend request is no longer available.',
          );
        }
        try {
          await _friendsService.acceptFriendRequest(request);
          return (status: ScannedFriendStatus.friends, error: null);
        } on FriendsFailure catch (e) {
          return (status: null, error: e.message);
        } catch (_) {
          return (status: null, error: 'Could not accept friend request.');
        }
      },
      onCancelRequestTap: () async {
        final request = _outgoingByUid[user.uid];
        if (request == null) {
          return (status: _statusFor(user.uid), error: null);
        }
        try {
          await _friendsService.cancelFriendRequest(request);
          return (status: ScannedFriendStatus.none, error: null);
        } on FriendsFailure catch (e) {
          return (status: null, error: e.message);
        } catch (_) {
          return (status: null, error: 'Could not cancel friend request.');
        }
      },
      onMessageTap: () {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChatRoomScreen(peer: user),
          ),
        );
      },
    );
  }

  Widget _buildTrailingAction({
    required UserProfile user,
    required ScannedFriendStatus status,
    required bool isBusy,
    required ConvoPalette palette,
  }) {
    if (isBusy) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: palette.primary,
        ),
      );
    }

    return switch (status) {
      ScannedFriendStatus.none => SizedBox(
        height: 34,
        child: FilledButton.icon(
          onPressed: () => _handleSendRequest(user),
          style: FilledButton.styleFrom(
            backgroundColor: palette.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const Icon(Icons.person_add_alt_1_rounded, size: 15),
          label: Text(
            'Add',
            style: AppTextStyles.toggleLabel.copyWith(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      ScannedFriendStatus.outgoingPending => SizedBox(
        height: 34,
        child: OutlinedButton(
          onPressed: () => _handleCancelRequest(user),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.textSecondary,
            side: BorderSide(color: palette.cardBorder),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'Cancel',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      ScannedFriendStatus.incomingPending => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 34,
            child: FilledButton(
              onPressed: () => _handleAcceptRequest(user),
              style: FilledButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Accept',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          SizedBox(
            width: 32,
            height: 32,
            child: IconButton(
              onPressed: () => _handleDeclineRequest(user),
              padding: EdgeInsets.zero,
              tooltip: 'Decline',
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: palette.textMuted,
              ),
            ),
          ),
        ],
      ),
      ScannedFriendStatus.friends => Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 15, color: palette.textMuted),
            const SizedBox(width: 4),
            Text(
              'Friends',
              style: AppTextStyles.toggleLabel.copyWith(
                color: palette.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    };
  }

  Widget _buildBody(ConvoPalette palette) {
    if (_currentUid == null) {
      return Center(
        child: Text(
          'Sign in to search for friends.',
          style: AppTextStyles.emptySubtitle.copyWith(
            color: palette.textMuted,
          ),
        ),
      );
    }

    if (_isSearching) {
      return Center(child: CircularProgressIndicator(color: palette.primary));
    }

    if (_searchError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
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
                _searchError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.emptySubtitle.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => _runSearch(_searchQuery),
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

    final visibleResults = _results
        .where((user) => !_blockedUids.contains(user.uid))
        .toList();

    if (visibleResults.isEmpty) {
      final hasQuery = _searchQuery.trim().isNotEmpty;
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hasQuery
                    ? Icons.search_off_rounded
                    : Icons.person_search_rounded,
                size: 40,
                color: palette.textMuted,
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                hasQuery ? 'No matching users' : 'No suggestions yet',
                style: AppTextStyles.emptyTitle.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                hasQuery
                    ? 'Try another name or @username.'
                    : 'Search by name or @username to add friends.',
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

    final sectionTitle = _searchQuery.trim().isNotEmpty
        ? 'RESULTS (${visibleResults.length})'
        : 'SUGGESTED';

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      itemCount: visibleResults.length + 1,
      separatorBuilder: (_, index) {
        if (index == 0) return const SizedBox.shrink();
        return Divider(
          height: 1,
          thickness: 1,
          indent: AppSpacing.lg + 46 + AppSpacing.s12,
          endIndent: AppSpacing.lg,
          color: palette.cardDivider,
        );
      },
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(
              sectionTitle,
              style: AppTextStyles.sectionHeader.copyWith(
                color: palette.sectionLabel,
              ),
            ),
          );
        }

        final user = visibleResults[index - 1];
        final status = _statusFor(user.uid);
        final isBusy = _busyUids.contains(user.uid);

        return InkWell(
          onTap: () => _openUserSheet(user),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 10,
            ),
            child: Row(
              children: [
                AppAvatar(
                  size: 46,
                  imageUrl: user.hasPhoto ? user.photoUrl : null,
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.chatTitle.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (user.username.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          user.handle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.chatSubtitle.copyWith(
                            color: palette.sectionLabel,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _buildTrailingAction(
                  user: user,
                  status: status,
                  isBusy: isBusy,
                  palette: palette,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasQuery = _searchQuery.isNotEmpty;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Add friends'),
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
                          hintText: 'Search name or @username',
                          trailingIcon: hasQuery
                              ? Icons.close_rounded
                              : Icons.qr_code_scanner_rounded,
                          trailingTooltip:
                              hasQuery ? 'Clear search' : 'Scan QR code',
                          onChanged: _onSearchChanged,
                          onTrailingTap: () {
                            if (hasQuery) {
                              _searchController.clear();
                              _onSearchChanged('');
                            } else {
                              _openQrScanner();
                            }
                          },
                        ),
                      ),
                      Expanded(child: _buildBody(palette)),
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