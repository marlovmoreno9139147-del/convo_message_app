import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_top_bar.dart';
import '../../auth/services/auth_service.dart';
import '../models/blocked_user.dart';
import '../services/profile_service.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final AuthService _authService = AuthService();
  final ProfileService _profileService = ProfileService();

  Stream<List<BlockedUser>>? _blockedStream;
  String? _unblockingUid;

  @override
  void initState() {
    super.initState();
    final uid = _authService.currentUser?.uid;
    if (uid != null) {
      _blockedStream =
          (_profileService as dynamic).streamBlockedUsers(uid);
    }
  }

  Future<void> _handleUnblock(BlockedUser user) async {
    if (_unblockingUid != null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: Text(
          'Unblock ${user.displayName}?',
          style: AppTextStyles.settingsTitle,
        ),
        content: Text(
          'They will be able to find you, view allowed stories, and send you messages again.',
          style: AppTextStyles.settingsSubtitle,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: AppTextStyles.toggleLabel.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Unblock',
              style: AppTextStyles.toggleLabel.copyWith(
                color: AppColors.link,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _unblockingUid = user.uid);
    try {
      await (_profileService as dynamic).setUserBlocked(user.uid, false);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, '${user.displayName} unblocked.');
    } on ProfileFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not unblock user.');
    } finally {
      if (mounted) setState(() => _unblockingUid = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppTopBar(title: 'Blocked users'),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: StreamBuilder<List<BlockedUser>>(
                    stream: _blockedStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: Text(
                              'Could not load blocked users right now.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.emptySubtitle,
                            ),
                          ),
                        );
                      }

                      final blockedUsers = snapshot.data ?? const [];
                      if (blockedUsers.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.block_rounded,
                                  size: 40,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(height: AppSpacing.s12),
                                Text(
                                  'No blocked users',
                                  style: AppTextStyles.emptyTitle,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'People you block will appear here.',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.emptySubtitle,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        itemCount: blockedUsers.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: AppColors.cardDivider,
                        ),
                        itemBuilder: (context, index) {
                          final blocked = blockedUsers[index];
                          final isBusy = _unblockingUid == blocked.uid;

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                AppAvatar(
                                  size: AppSpacing.avatarSm + 6,
                                  imageUrl: blocked.hasPhoto
                                      ? blocked.photoUrl
                                      : null,
                                ),
                                const SizedBox(width: AppSpacing.s12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        blocked.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.settingsTitle,
                                      ),
                                      if (blocked.handle.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          blocked.handle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.settingsSubtitle,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                if (isBusy)
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                else
                                  TextButton(
                                    onPressed: () => _handleUnblock(blocked),
                                    child: Text(
                                      'Unblock',
                                      style: AppTextStyles.toggleLabel.copyWith(
                                        color: AppColors.link,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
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
