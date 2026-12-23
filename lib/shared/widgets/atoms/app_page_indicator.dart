import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/convo_palette.dart';

class AppPageIndicator extends StatelessWidget {
  const AppPageIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
  });

  final int count;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final bool isActive = index == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          margin: EdgeInsets.only(
            right: index == count - 1 ? 0 : AppSpacing.sm,
          ),
          width: isActive ? 24 : 14,
          height: 5,
          decoration: BoxDecoration(
            color: isActive ? palette.primary : palette.cardBorder,
            borderRadius: BorderRadius.circular(100),
          ),
        );
      }),
    );
  }
}
