import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';
import '../../../shared/utils/app_snackbar.dart';
import '../models/friend_entry.dart';
import '../models/story_item.dart';
import '../services/friends_service.dart';
import '../widgets/friend_time_formatter.dart';
import '../widgets/story/atoms/story_caption_pill.dart';
import '../widgets/story/atoms/story_progress_bar.dart';
import '../widgets/story/story_author_header.dart';
import '../widgets/story/story_reaction_bar.dart';
import '../widgets/story/story_viewers_bar.dart';
import '../widgets/story/story_viewers_sheet.dart';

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
    with TickerProviderStateMixin {
  static const Duration _storyDuration = Duration(seconds: 5);

  late final AnimationController _progressController;
  late final AnimationController _burstController;
  late List<StoryItem> _stories;
  late final String? _currentUid;

  int _currentIndex = 0;
  StreamSubscription<StoryItem?>? _activeStorySub;
  StreamSubscription<Map<String, FriendPresence>>? _profilesSub;
  String _trackedProfilesKey = '';
  Map<String, FriendPresence> _viewerProfiles =
      const <String, FriendPresence>{};

  final Map<String, StoryReactionType?> _optimisticReactions =
      <String, StoryReactionType?>{};
  bool _isMutatingReaction = false;
  int _activeOverlays = 0;
  String? _burstEmoji;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid;
    _stories = List<StoryItem>.from(widget.group.stories);

    final uid = _currentUid;
    final firstUnseen = (uid == null || widget.group.isMine)
        ? -1
        : _stories.indexWhere((s) => !s.isViewedBy(uid));
    _currentIndex = firstUnseen >= 0 ? firstUnseen : 0;

    _progressController =
        AnimationController(vsync: this, duration: _storyDuration)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _advanceStory();
            }
          });

    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _bindCurrentStory();
    _markCurrentViewed();
    _progressController.forward();
  }

  @override
  void dispose() {
    _activeStorySub?.cancel();
    _profilesSub?.cancel();
    _progressController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  StoryItem get _currentStory => _stories[_currentIndex];

  bool get _isMine =>
      _currentUid != null && _currentStory.authorUid == _currentUid;

  StoryReactionType? get _selectedReaction {
    final storyId = _currentStory.id;
    if (_optimisticReactions.containsKey(storyId)) {
      return _optimisticReactions[storyId];
    }
    final uid = _currentUid;
    if (uid == null) return null;
    return _currentStory.reactionFor(uid);
  }

  void _bindCurrentStory() {
    _activeStorySub?.cancel();
    final storyId = _currentStory.id;

    _syncViewerProfiles(_currentStory);
    _activeStorySub = widget.friendsService
        .streamStory(storyId)
        .listen(
          (updated) {
            if (!mounted || updated == null) return;
            final idx = _stories.indexWhere((s) => s.id == updated.id);
            if (idx < 0) return;

            setState(() {
              _stories[idx] = updated;
              if (_optimisticReactions.containsKey(updated.id) &&
                  !_isMutatingReaction) {
                final uid = _currentUid;
                final serverVal = uid != null ? updated.reactionFor(uid) : null;
                if (serverVal == _optimisticReactions[updated.id]) {
                  _optimisticReactions.remove(updated.id);
                }
              }
            });
            if (idx == _currentIndex) {
              _syncViewerProfiles(updated);
            }
          },
          onError: (_) {
            // Keep displaying the loaded story snapshot on transient errors.
          },
        );
  }

  void _syncViewerProfiles(StoryItem story) {
    if (_currentUid == null || story.authorUid != _currentUid) return;
    final previewIds = story.nonAuthorViewerUids.take(5).toList()..sort();
    final key = previewIds.join(',');
    if (key == _trackedProfilesKey) return;

    _trackedProfilesKey = key;
    _profilesSub?.cancel();
    if (previewIds.isEmpty) {
      if (mounted) {
        setState(() => _viewerProfiles = const <String, FriendPresence>{});
      }
      return;
    }

    _profilesSub = widget.friendsService
        .streamProfilesMap(previewIds)
        .listen(
          (map) {
            if (!mounted) return;
            setState(() => _viewerProfiles = map);
          },
          onError: (_) {
            // Ignore transient profile preview lookup errors.
          },
        );
  }

  void _markCurrentViewed() {
    final uid = _currentUid;
    if (uid == null) return;
    final story = _currentStory;
    if (story.authorUid == uid) return;
    if (!story.isViewedBy(uid)) {
      widget.friendsService.markStoryViewed(
        story.id,
        authorUid: story.authorUid,
      );
    }
  }

  void _enterOverlay() {
    _activeOverlays++;
    _progressController.stop();
  }

  void _exitOverlay() {
    if (_activeOverlays > 0) _activeOverlays--;
    if (!mounted || _activeOverlays > 0) return;
    _progressController.forward();
  }

  void _pauseProgress() {
    _progressController.stop();
  }

  void _resumeProgress() {
    if (!mounted || _activeOverlays > 0) return;
    _progressController.forward();
  }

  void _advanceStory() {
    if (_currentIndex < _stories.length - 1) {
      setState(() => _currentIndex++);
      _bindCurrentStory();
      _markCurrentViewed();
      _progressController.forward(from: 0);
    } else if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _previousStory() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _bindCurrentStory();
      _markCurrentViewed();
    }
    _progressController.forward(from: 0);
  }

  Future<void> _handleReaction(StoryReactionType reaction) async {
    if (_isMine || _isMutatingReaction) return;
    final storyId = _currentStory.id;
    final previous = _selectedReaction;
    final next = previous == reaction ? null : reaction;

    setState(() {
      _optimisticReactions[storyId] = next;
      _isMutatingReaction = true;
      if (next != null) {
        _burstEmoji = next.emoji;
      }
    });

    if (next != null) {
      _burstController.forward(from: 0);
    }

    try {
      await widget.friendsService.setStoryReaction(
        storyId: storyId,
        reaction: next,
      );
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      setState(() => _optimisticReactions[storyId] = previous);
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _optimisticReactions[storyId] = previous);
      AppSnackBar.showError(context, 'Could not save reaction.');
    } finally {
      if (mounted) {
        setState(() => _isMutatingReaction = false);
      }
    }
  }

  Future<void> _openViewersSheet() async {
    if (!_isMine) return;
    _enterOverlay();
    try {
      await StoryViewersSheet.show(
        context,
        story: _currentStory,
        friendsService: widget.friendsService,
        onDeleteTap: _confirmDeleteCurrent,
      );
    } finally {
      _exitOverlay();
    }
  }

  Future<void> _confirmMuteAuthor() async {
    if (_isMine) return;
    _enterOverlay();
    var closingScreen = false;

    try {
      final firstName = firstNameOf(widget.group.authorName);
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
              "Mute $firstName's stories?",
              style: AppTextStyles.settingsTitle.copyWith(
                color: palette.textPrimary,
              ),
            ),
            content: Text(
              "You won't see ${widget.group.authorName}'s stories in your Stories feed until you unmute them.",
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
                  'Mute',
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

      if (!mounted || confirmed != true) return;

      await widget.friendsService.muteStoryAuthor(
        authorUid: widget.group.authorUid,
        displayName: widget.group.authorName,
        photoUrl: widget.group.authorPhotoUrl,
      );
      if (!mounted) return;
      closingScreen = true;
      AppSnackBar.showSuccess(context, "$firstName's stories are muted.");
      Navigator.of(context).maybePop();
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not mute stories.');
    } finally {
      if (!closingScreen) {
        _exitOverlay();
      } else if (_activeOverlays > 0) {
        _activeOverlays--;
      }
    }
  }

  Future<void> _confirmDeleteCurrent() async {
    _enterOverlay();
    var deletedAndClosed = false;

    try {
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

      if (!mounted || confirmed != true) return;

      final deletedId = _currentStory.id;
      await widget.friendsService.deleteStory(deletedId);
      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Story deleted.');

      final remaining = _stories.where((s) => s.id != deletedId).toList();
      if (remaining.isEmpty) {
        deletedAndClosed = true;
        Navigator.of(context).maybePop();
        return;
      }

      setState(() {
        _stories = remaining;
        if (_currentIndex >= _stories.length) {
          _currentIndex = _stories.length - 1;
        }
      });
      _bindCurrentStory();
      _progressController.value = 0;
    } on FriendsFailure catch (e) {
      if (!mounted) return;
      AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.showError(context, 'Could not delete story.');
    } finally {
      if (!deletedAndClosed) {
        _exitOverlay();
      } else if (_activeOverlays > 0) {
        _activeOverlays--;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = _currentStory;
    final isMine = _isMine;
    final title = isMine ? 'Your story' : widget.group.authorName;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (_) => _pauseProgress(),
            onLongPressEnd: (_) => _resumeProgress(),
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
                        Color(0xA6000000),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xC2000000),
                      ],
                      stops: [0.0, 0.24, 0.68, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_burstEmoji != null)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _burstController,
                builder: (context, _) {
                  if (!_burstController.isAnimating) {
                    return const SizedBox.shrink();
                  }
                  final t = Curves.easeOutCubic.transform(
                    _burstController.value,
                  );
                  return Center(
                    child: Transform.translate(
                      offset: Offset(0, -64 * t),
                      child: Transform.scale(
                        scale: 0.7 + 0.9 * (t < 0.4 ? t / 0.4 : 1.0),
                        child: Opacity(
                          opacity: (1 - t).clamp(0.0, 1.0),
                          child: Text(
                            _burstEmoji!,
                            style: const TextStyle(fontSize: 72),
                          ),
                        ),
                      ),
                    ),
                  );
                },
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
                  StoryProgressBar(
                    count: _stories.length,
                    currentIndex: _currentIndex,
                    progress: _progressController,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  StoryAuthorHeader(
                    title: title,
                    photoUrl: widget.group.authorPhotoUrl,
                    createdAt: story.createdAt,
                    expiresAt: story.effectiveExpiresAt,
                    isMine: isMine,
                    onDelete: isMine ? _confirmDeleteCurrent : null,
                    onMute: !isMine ? _confirmMuteAuthor : null,
                    onClose: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  if (story.caption.isNotEmpty) ...[
                    IgnorePointer(child: StoryCaptionPill(text: story.caption)),
                    const SizedBox(height: AppSpacing.s12),
                  ],
                  if (isMine)
                    StoryViewersBar(
                      story: story,
                      profilesMap: _viewerProfiles,
                      onTap: _openViewersSheet,
                    )
                  else
                    StoryReactionBar(
                      selectedReaction: _selectedReaction,
                      isBusy: _isMutatingReaction,
                      onReactionSelected: _handleReaction,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
