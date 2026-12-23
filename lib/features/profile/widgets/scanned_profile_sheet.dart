import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../../../shared/widgets/atoms/app_primary_button.dart';
import '../models/user_profile.dart';

enum ScannedFriendStatus { none, outgoingPending, incomingPending, friends }

typedef ScannedFriendAction =
    Future<({ScannedFriendStatus? status, String? error})> Function();

abstract final class ScannedProfileSheet {
  static Future<void> show(
    BuildContext context, {
    required String targetUid,
    required UserProfile profile,
    required VoidCallback onMessageTap,
    ScannedFriendStatus initialFriendStatus = ScannedFriendStatus.none,
    ScannedFriendAction? onAddFriendTap,
    ScannedFriendAction? onAcceptRequestTap,
    ScannedFriendAction? onCancelRequestTap,
  }) {
    final palette = context.palette;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: palette.cardBorder),
      ),
      builder: (_) => _ScannedProfileSheetBody(
        profile: profile,
        initialFriendStatus: initialFriendStatus,
        onMessageTap: onMessageTap,
        onAddFriendTap: onAddFriendTap,
        onAcceptRequestTap: onAcceptRequestTap,
        onCancelRequestTap: onCancelRequestTap,
      ),
    );
  }
}

class _ScannedProfileSheetBody extends StatefulWidget {
  const _ScannedProfileSheetBody({
    required this.profile,
    required this.initialFriendStatus,
    required this.onMessageTap,
    this.onAddFriendTap,
    this.onAcceptRequestTap,
    this.onCancelRequestTap,
  });

  final UserProfile profile;
  final ScannedFriendStatus initialFriendStatus;
  final VoidCallback onMessageTap;
  final ScannedFriendAction? onAddFriendTap;
  final ScannedFriendAction? onAcceptRequestTap;
  final ScannedFriendAction? onCancelRequestTap;

  @override
  State<_ScannedProfileSheetBody> createState() =>
      _ScannedProfileSheetBodyState();
}

class _ScannedProfileSheetBodyState extends State<_ScannedProfileSheetBody> {
  late ScannedFriendStatus _status = widget.initialFriendStatus;
  bool _isUpdating = false;
  String? _errorMessage;

  bool get _showFriendControl =>
      widget.onAddFriendTap != null ||
      widget.onAcceptRequestTap != null ||
      widget.onCancelRequestTap != null ||
      _status == ScannedFriendStatus.friends;

  Future<void> _runAction(ScannedFriendAction action) async {
    if (_isUpdating) return;
    setState(() {
      _isUpdating = true;
      _errorMessage = null;
    });

    try {
      final result = await action();
      if (!mounted) return;
      setState(() {
        if (result.status != null) {
          _status = result.status!;
        }
        _errorMessage = result.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  Widget _buildFriendControl(ConvoPalette palette) {
    return switch (_status) {
      ScannedFriendStatus.none => SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          onPressed: _isUpdating || widget.onAddFriendTap == null
              ? null
              : () => _runAction(widget.onAddFriendTap!),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.primary,
            side: BorderSide(color: palette.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          icon: _isUpdating
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.primary,
                  ),
                )
              : const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(
            _isUpdating ? 'Sending...' : 'Add friend',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      ScannedFriendStatus.incomingPending => SizedBox(
        height: 48,
        child: OutlinedButton.icon(
          onPressed: _isUpdating || widget.onAcceptRequestTap == null
              ? null
              : () => _runAction(widget.onAcceptRequestTap!),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.primary,
            side: BorderSide(color: palette.primary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          icon: _isUpdating
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.primary,
                  ),
                )
              : const Icon(Icons.person_add_alt_1_rounded, size: 18),
          label: Text(
            _isUpdating ? 'Accepting...' : 'Accept friend request',
            style: AppTextStyles.toggleLabel.copyWith(
              color: palette.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      ScannedFriendStatus.outgoingPending => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Row(
          children: [
            Icon(
              Icons.hourglass_top_rounded,
              size: 18,
              color: palette.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Request sent',
                style: AppTextStyles.toggleLabel.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (widget.onCancelRequestTap != null)
              TextButton(
                onPressed: _isUpdating
                    ? null
                    : () => _runAction(widget.onCancelRequestTap!),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: _isUpdating
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.dangerText,
                        ),
                      )
                    : Text(
                        'Cancel',
                        style: AppTextStyles.toggleLabel.copyWith(
                          color: palette.dangerText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
          ],
        ),
      ),
      ScannedFriendStatus.friends => Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_rounded, size: 18, color: palette.textSecondary),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Friends',
              style: AppTextStyles.toggleLabel.copyWith(
                color: palette.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final profile = widget.profile;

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
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: AppAvatar(
                size: AppSpacing.avatarXl,
                imageUrl: profile.hasPhoto ? profile.photoUrl : null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              profile.displayName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.profileName.copyWith(
                color: palette.textPrimary,
              ),
            ),
            if (profile.username.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                profile.handle,
                textAlign: TextAlign.center,
                style: AppTextStyles.profileHandle.copyWith(
                  color: palette.sectionLabel,
                ),
              ),
            ],
            if (profile.bio.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s12),
              Text(
                profile.bio.trim(),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.settingsSubtitle.copyWith(
                  color: palette.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(
              label: 'Message',
              onPressed: () {
                Navigator.of(context).pop();
                widget.onMessageTap();
              },
            ),
            if (_showFriendControl) ...[
              const SizedBox(height: AppSpacing.s12),
              _buildFriendControl(palette),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: AppTextStyles.settingsSubtitle.copyWith(
                  color: palette.dangerText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
