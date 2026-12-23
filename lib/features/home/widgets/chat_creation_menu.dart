import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/convo_palette.dart';
import 'chat_creation_button.dart';

class ChatCreationMenu extends StatefulWidget {
  const ChatCreationMenu({
    super.key,
    required this.animation,
    required this.isOpen,
    required this.onConvoAiTap,
    required this.onCreateGroupChatTap,
    required this.onNewChatTap,
  });

  final Animation<double> animation;
  final bool isOpen;
  final VoidCallback onConvoAiTap;
  final VoidCallback onCreateGroupChatTap;
  final VoidCallback onNewChatTap;

  @override
  State<ChatCreationMenu> createState() => _ChatCreationMenuState();
}

class _ChatCreationMenuState extends State<ChatCreationMenu> {
  // Ordered bottom -> top so items nearest the "+" button pop in first.
  static const List<(double start, double end)> _intervals = [
    (0.00, 0.72), // New Chat
    (0.12, 0.86), // Create Group Chat
    (0.24, 1.00), // Convo AI
  ];

  late List<CurvedAnimation> _fadeAnims;
  late List<CurvedAnimation> _scaleCurves;
  late List<CurvedAnimation> _slideCurves;

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  @override
  void didUpdateWidget(covariant ChatCreationMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _disposeAnimations();
      _initAnimations();
    }
  }

  void _initAnimations() {
    _fadeAnims = _intervals
        .map(
          (range) => CurvedAnimation(
            parent: widget.animation,
            curve: Interval(range.$1, range.$2, curve: Curves.easeOut),
            reverseCurve: Interval(range.$1, range.$2, curve: Curves.easeIn),
          ),
        )
        .toList();

    _scaleCurves = _intervals
        .map(
          (range) => CurvedAnimation(
            parent: widget.animation,
            curve: Interval(range.$1, range.$2, curve: Curves.easeOutBack),
            reverseCurve: Interval(
              range.$1,
              range.$2,
              curve: Curves.easeInCubic,
            ),
          ),
        )
        .toList();

    _slideCurves = _intervals
        .map(
          (range) => CurvedAnimation(
            parent: widget.animation,
            curve: Interval(range.$1, range.$2, curve: Curves.easeOutCubic),
            reverseCurve: Interval(
              range.$1,
              range.$2,
              curve: Curves.easeInCubic,
            ),
          ),
        )
        .toList();
  }

  void _disposeAnimations() {
    for (final anim in _fadeAnims) {
      anim.dispose();
    }
    for (final anim in _scaleCurves) {
      anim.dispose();
    }
    for (final anim in _slideCurves) {
      anim.dispose();
    }
  }

  @override
  void dispose() {
    _disposeAnimations();
    super.dispose();
  }

  Widget _buildAnimatedItem(int staggerIndex, Widget child) {
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.45),
      end: Offset.zero,
    ).animate(_slideCurves[staggerIndex]);

    final scale = Tween<double>(
      begin: 0.82,
      end: 1.0,
    ).animate(_scaleCurves[staggerIndex]);

    return FadeTransition(
      opacity: _fadeAnims[staggerIndex],
      child: SlideTransition(
        position: slide,
        child: ScaleTransition(
          alignment: Alignment.centerRight,
          scale: scale,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        if (widget.animation.isDismissed) {
          return const SizedBox.shrink();
        }
        return IgnorePointer(ignoring: !widget.isOpen, child: child);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildAnimatedItem(
            2,
            ChatCreationButton(
              label: 'Convo AI',
              leading: Image.asset(
                AppAssets.logo,
                width: 24,
                height: 24,
                fit: BoxFit.contain,
              ),
              onTap: widget.onConvoAiTap,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          _buildAnimatedItem(
            1,
            ChatCreationButton(
              label: 'Create Group Chat',
              leading: Icon(
                Icons.people_outline_rounded,
                size: 22,
                color: palette.textPrimary,
              ),
              onTap: widget.onCreateGroupChatTap,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          _buildAnimatedItem(
            0,
            ChatCreationButton(
              label: 'New Chat',
              leading: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 20,
                color: palette.textPrimary,
              ),
              onTap: widget.onNewChatTap,
            ),
          ),
        ],
      ),
    );
  }
}
