import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../../../shared/widgets/atoms/app_avatar.dart';
import '../models/story_item.dart';
import '../services/friends_service.dart';
import '../widgets/friend_time_formatter.dart';

class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({
    super.key,
    required this.group,
    required this.friendsService,
  });

  final StoryGroup group;
  final FriendsService friendsService;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _storyDuration = Duration(seconds: 5);

  late final AnimationController _progressController;
  late List<StoryItem> _stories;
  late String? _currentUid;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _stories = List<StoryItem>.from(widget.group.stories);

    final firstUnseen = _currentUid == null
        ? -1
        : _stories.indexWhere((s) => !s.isViewedBy(_currentUid!));
    _currentIndex = firstUnseen >= 0 ? firstUnseen : 0;

    _progressController =
        AnimationController(vsync: this, duration: _storyDuration)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _advanceStory();
            }
          });

    _markCurrentViewed();
    _progressController.forward();
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  StoryItem get _currentStory => _stories[_currentIndex];

  void _markCurrentViewed() {
    final uid = _currentUid;
    if (uid == null) return;
    if (!_currentStory.isViewedBy(uid)) {
      widget.friendsService.markStoryViewed(_currentStory.id);
    }
  }

  void _advanceStory() {
    if (_currentIndex < _stories.length - 1) {
      setState(() => _currentIndex++);
      _markCurrentViewed();
      _progressController.forward(from: 0);
    } else if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _previousStory() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _markCurrentViewed();
    }
    _progressController.forward(from: 0);
  }

  Future<void> _confirmDeleteCurrent() async {
    _progressController.stop();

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
            'Delete story?',
            style: AppTextStyles.settingsTitle.copyWith(
              color: palette.textPrimary,
            ),
          ),
          content: Text(
            'This removes the story immediately for all your friends.',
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
                'Delete',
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

    if (!mounted) return;
    if (confirmed != true) {
      _progressController.forward();
      return;
    }

    try {
      final deletedId = _currentStory.id;
      await widget.friendsService.deleteStory(deletedId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Story deleted.');

      final remaining = _stories.where((s) => s.id != deletedId).toList();
      if (remaining.isEmpty) {
        Navigator.of(context).maybePop();
        return;
      }

      setState(() {
        _stories = remaining;
        if (_currentIndex >= _stories.length) {
          _currentIndex = _stories.length - 1;
        }
      });
      _progressController.forward(from: 0);
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
      _progressController.forward();
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not delete story.');
      _progressController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = _currentStory;
    final isMine = _currentUid != null && story.authorUid == _currentUid;
    final title = isMine ? 'Your story' : widget.group.authorName;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onLongPressStart: (_) => _progressController.stop(),
        onLongPressEnd: (_) => _progressController.forward(),
        onTapUp: (details) {
          final width = MediaQuery.sizeOf(context).width;
          if (details.localPosition.dx < width * 0.35) {
            _previousStory();
          } else {
            _advanceStory();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              story.imageUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              },
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 48,
                  color: Colors.white54,
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x99000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xAA000000),
                  ],
                  stops: [0.0, 0.22, 0.72, 1.0],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _progressController,
                      builder: (context, _) {
                        return Row(
                          children: [
                            for (int i = 0; i < _stories.length; i++) ...[
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(100),
                                  child: LinearProgressIndicator(
                                    minHeight: 3,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.3,
                                    ),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                    value: i < _currentIndex
                                        ? 1
                                        : (i == _currentIndex
                                              ? _progressController.value
                                              : 0),
                                  ),
                                ),
                              ),
                              if (i < _stories.length - 1)
                                const SizedBox(width: 4),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Row(
                      children: [
                        AppAvatar(
                          size: 38,
                          imageUrl: widget.group.hasAuthorPhoto
                              ? widget.group.authorPhotoUrl
                              : null,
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
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                formatRelativeTime(story.createdAt),
                                style: AppTextStyles.captionMuted.copyWith(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isMine)
                          IconButton(
                            onPressed: _confirmDeleteCurrent,
                            tooltip: 'Delete story',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          tooltip: 'Close',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (story.caption.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.s12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          story.caption,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: Colors.white,
                            height: 1.38,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
