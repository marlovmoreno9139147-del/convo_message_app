import 'package:flutter/material.dart';

import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/theme/convo_palette.dart';

class GroupMemberCountBadge extends StatelessWidget {
  const GroupMemberCountBadge({
    super.key,
    required this.count,
  });

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasSelection = count > 0;
    final label = '$count selected';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: hasSelection ? 10 : 0,
        vertical: hasSelection ? 3 : 0,
      ),
      decoration: BoxDecoration(
        color: hasSelection
            ? palette.primary.withValues(alpha: context.isDarkMode ? 0.16 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontSize: 12.5,
          fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w400,
          color: hasSelection ? palette.link : palette.textMuted,
        ),
      ),
    );
  }
}
