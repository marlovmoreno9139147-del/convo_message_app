import 'package:flutter/material.dart';

/// Atom: segmented progress indicator bar rendered at the top of a story.
class StoryProgressBar extends StatelessWidget {
  const StoryProgressBar({
    super.key,
    required this.count,
    required this.currentIndex,
    required this.progress,
  });

  final int count;
  final int currentIndex;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        return Row(
          children: [
            for (int i = 0; i < count; i++) ...[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: Colors.white.withValues(alpha: 0.3),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                    value: i < currentIndex
                        ? 1
                        : (i == currentIndex ? progress.value : 0),
                  ),
                ),
              ),
              if (i < count - 1) const SizedBox(width: 4),
            ],
          ],
        );
      },
    );
  }
}
