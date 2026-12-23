import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../../../shared/widgets/atoms/app_segmented_toggle.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../../chat/screens/chat_room_screen.dart';
import '../../friends/models/friend_request.dart';
import '../../friends/services/friends_service.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../utils/qr_payload.dart';
import '../widgets/my_qr_card.dart';
import '../widgets/qr_scanner_view.dart';
import '../widgets/scanned_profile_sheet.dart';
import 'privacy_screen.dart';

class QrCodeScreen extends StatefulWidget {
  const QrCodeScreen({
    super.key,
    this.initialProfile,
    this.initialTabIndex = 0,
  });

  final UserProfile? initialProfile;

  /// `0` opens on **My code** (from Profile), `1` opens on **Scan** (from Home search).
  final int initialTabIndex;

  @override
  State<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends State<QrCodeScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();
  final FriendsService _friendsService = FriendsService();

  Stream<UserProfile?>? _profileStream;
  late int _selectedTab = widget.initialTabIndex.clamp(0, 1);

  bool _isEnsuringToken = false;
  bool _isResetting = false;
  String? _tokenError;

  @override
  void initState() {
    super.initState();
    final uid = _authService.currentUser?.uid;
    if (uid != null) {
      _profileStream = _profileService.streamProfile(uid);
      final initialToken = widget.initialProfile?.qrToken.trim() ?? '';
      if (initialToken.isEmpty) {
        _ensureToken();
      }
    }
  }

  Future<void> _ensureToken() async {
    if (_isEnsuringToken) return;
    setState(() {
      _isEnsuringToken = true;
      _tokenError = null;
    });
    try {
      await _profileService.ensureQrToken();
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      setState(() => _tokenError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _tokenError = 'Could not generate your QR code.');
    } finally {
      if (mounted) {
        setState(() => _isEnsuringToken = false);
      }
    }
  }

  Future<void> _copyLink(String token) async {
    await Clipboard.setData(ClipboardData(text: QrPayload.encode(token)));
    if (!mounted) return;
    AppSnackBar.showSuccess(context, 'QR link copied to clipboard.');
  }

  Future<void> _handleResetQr() async {
    if (_isResetting) return;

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
            'Reset QR code?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'Your previously shared QR code and link will stop working immediately, and a new one will appear here.',
            style: AppTextStyles.settingsSubtitle.copyWith(
              color: palette.sectionLabel,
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
                'Reset',
                style: AppTextStyles.dangerButtonLabel.copyWith(
                  color: palette.dangerText,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isResetting = true);
    try {
      await _profileService.resetQrToken();
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'QR code reset.');
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not reset QR code.');
    } finally {
      if (mounted) setState(() => _isResetting = false);
    }
  }

  Future<({FriendRequest? request, String? status})> _fetchRequestForPair({
    required String currentUid,
    required String targetUid,
    required bool isOutgoing,
  }) async {
    final snap = await FirebaseFirestore.instance
        .collection('friend_requests')
        .where('fromUid', isEqualTo: isOutgoing ? currentUid : targetUid)
        .where('toUid', isEqualTo: isOutgoing ? targetUid : currentUid)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return (request: null, status: null);
    final doc = snap.docs.first;
    return (
      request: FriendRequest.fromDoc(doc),
      status: doc.data()['status'] as String?,
    );
  }

  Future<ScannedFriendStatus> _loadInitialFriendStatus({
    required String currentUid,
    required String targetUid,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final friendRef = firestore
        .collection('users')
        .doc(currentUid)
        .collection('friends')
        .doc(targetUid);
    final reqRef = firestore
        .collection('friend_requests')
        .doc(FriendsService.pairIdFor(currentUid, targetUid));

    try {
      final snapshots = await Future.wait([friendRef.get(), reqRef.get()]);
      final friendDoc = snapshots[0];
      final reqDoc = snapshots[1];

      if (friendDoc.exists) {
        return ScannedFriendStatus.friends;
      }
      if (reqDoc.exists) {
        final data = reqDoc.data();
        final reqStatus = data?['status'] as String?;
        if (reqStatus == 'accepted') {
          return ScannedFriendStatus.friends;
        }
        if (reqStatus == 'pending') {
          return data?['fromUid'] == currentUid
              ? ScannedFriendStatus.outgoingPending
              : ScannedFriendStatus.incomingPending;
        }
      }
    } on FirebaseException catch (e) {
      debugPrint('QR friend status check failed: ${e.message}');
    }
    return ScannedFriendStatus.none;
  }

  Future<void> _handleCodeScanned(String rawValue) async {
    final token = QrPayload.parseToken(rawValue);
    if (token == null) {
      if (mounted) {
        AppSnackBar.showError(context, 'Not a valid Convo QR code.');
      }
      return;
    }

    try {
      final result = await _profileService.resolveQrToken(token);
      if (!mounted) return;

      if (result == null) {
        AppSnackBar.showError(context, 'This QR code is invalid or was reset.');
        return;
      }

      final currentUid = _authService.currentUser?.uid;
      if (currentUid == null) {
        AppSnackBar.showError(context, 'Sign in to scan QR codes.');
        return;
      }

      final (targetUid, targetProfile) = result;
      if (targetUid == currentUid) {
        AppSnackBar.showError(context, "That's your own QR code.");
        return;
      }

      if (!targetProfile.privacy.allowQrDiscovery) {
        AppSnackBar.showError(
          context,
          'This user has QR code discovery turned off.',
        );
        return;
      }

      final initialFriendStatus = await _loadInitialFriendStatus(
        currentUid: currentUid,
        targetUid: targetUid,
      );
      if (!mounted) return;

      await ScannedProfileSheet.show(
        context,
        targetUid: targetUid,
        profile: targetProfile,
        initialFriendStatus: initialFriendStatus,
        onAddFriendTap: () async {
          try {
            await _friendsService.sendFriendRequest(targetProfile);
            return (status: ScannedFriendStatus.outgoingPending, error: null);
          } on FriendsFailure catch (e) {
            return (status: null, error: e.message);
          } catch (_) {
            return (status: null, error: 'Could not send friend request.');
          }
        },
        onAcceptRequestTap: () async {
          try {
            final fetched = await _fetchRequestForPair(
              currentUid: currentUid,
              targetUid: targetUid,
              isOutgoing: false,
            );
            if (fetched.request == null || fetched.status != 'pending') {
              if (fetched.status == 'accepted') {
                return (status: ScannedFriendStatus.friends, error: null);
              }
              return (
                status: ScannedFriendStatus.none,
                error: 'This friend request is no longer available.',
              );
            }
            await _friendsService.acceptFriendRequest(fetched.request!);
            return (status: ScannedFriendStatus.friends, error: null);
          } on FriendsFailure catch (e) {
            return (status: null, error: e.message);
          } on FirebaseException catch (e) {
            return (
              status: null,
              error: e.message ?? 'Could not accept friend request.',
            );
          } catch (_) {
            return (status: null, error: 'Could not accept friend request.');
          }
        },
        onCancelRequestTap: () async {
          try {
            final fetched = await _fetchRequestForPair(
              currentUid: currentUid,
              targetUid: targetUid,
              isOutgoing: true,
            );
            if (fetched.request == null || fetched.status != 'pending') {
              if (fetched.status == 'accepted') {
                return (
                  status: ScannedFriendStatus.friends,
                  error: 'Request was already accepted.',
                );
              }
              return (status: ScannedFriendStatus.none, error: null);
            }
            await _friendsService.cancelFriendRequest(fetched.request!);
            return (status: ScannedFriendStatus.none, error: null);
          } on FriendsFailure catch (e) {
            return (status: null, error: e.message);
          } on FirebaseException catch (e) {
            return (
              status: null,
              error: e.message ?? 'Could not cancel friend request.',
            );
          } catch (_) {
            return (status: null, error: 'Could not cancel friend request.');
          }
        },
        onMessageTap: () {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChatRoomScreen(peer: targetProfile),
            ),
          );
        },
      );
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not look up this QR code.');
    }
  }

  Widget _buildMyCodeTab(UserProfile? profile, ConvoPalette palette) {
    final user = _authService.currentUser;
    final token = profile?.qrToken.trim() ?? '';
    final displayName =
        profile?.displayName ?? user?.displayName ?? 'Convo User';
    final handle = (profile != null && profile.username.isNotEmpty)
        ? profile.handle
        : '@user';
    final photoUrl = profile != null
        ? (profile.hasPhoto ? profile.photoUrl : null)
        : user?.photoURL;
    final discoveryDisabled =
        profile != null && !profile.privacy.allowQrDiscovery;

    if (token.isEmpty) {
      if (_tokenError != null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.qr_code_2_rounded, size: 44, color: palette.textMuted),
              const SizedBox(height: AppSpacing.s12),
              Text(
                _tokenError!,
                textAlign: TextAlign.center,
                style: AppTextStyles.emptySubtitle.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(label: 'Try again', onPressed: _ensureToken),
            ],
          ),
        );
      }
      return Center(child: CircularProgressIndicator(color: palette.primary));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MyQrCard(
            displayName: displayName,
            handle: handle,
            photoUrl: photoUrl,
            qrData: QrPayload.encode(token),
          ),
          if (discoveryDisabled) ...[
            const SizedBox(height: AppSpacing.md),
            InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PrivacyScreen(initialProfile: profile),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  border: Border.all(color: palette.cardBorder),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.visibility_off_outlined,
                      size: 20,
                      color: palette.dangerText,
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text(
                        'QR discovery is turned off. Tap to enable it in Privacy.',
                        style: AppTextStyles.settingsSubtitle.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: palette.chevron,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppPrimaryButton(
            label: 'Copy link',
            onPressed: () => _copyLink(token),
          ),
          const SizedBox(height: AppSpacing.s12),
          Center(
            child: TextButton.icon(
              onPressed: _isResetting ? null : _handleResetQr,
              icon: _isResetting
                  ? SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.dangerText,
                      ),
                    )
                  : Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: palette.dangerText,
                    ),
              label: Text(
                _isResetting ? 'Resetting...' : 'Reset QR code',
                style: AppTextStyles.dangerButtonLabel.copyWith(
                  color: palette.dangerText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: Column(
        children: [
          AppTopBar(title: _selectedTab == 0 ? 'My QR code' : 'Scan QR code'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: AppSegmentedToggle(
                            options: const ['My code', 'Scan'],
                            selectedIndex: _selectedTab,
                            onChanged: (index) {
                              if (_selectedTab == index) return;
                              setState(() => _selectedTab = index);
                            },
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Expanded(
                          child: _selectedTab == 0
                              ? StreamBuilder<UserProfile?>(
                                  stream: _profileStream,
                                  initialData: widget.initialProfile,
                                  builder: (context, snapshot) {
                                    return _buildMyCodeTab(
                                      snapshot.data,
                                      palette,
                                    );
                                  },
                                )
                              : QrScannerView(
                                  onCodeScanned: _handleCodeScanned,
                                ),
                        ),
                      ],
                    ),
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
