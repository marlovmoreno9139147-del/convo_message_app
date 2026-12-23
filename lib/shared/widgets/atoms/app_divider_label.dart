import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class AppDividerLabel extends StatelessWidget {
  const AppDividerLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        Expanded(
          child: Divider(color: palette.cardDivider, thickness: 1, height: 1),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label,
            style: AppTextStyles.captionMuted.copyWith(
              color: palette.textMuted,
            ),
          ),
        ),
        Expanded(
          child: Divider(color: palette.cardDivider, thickness: 1, height: 1),
        ),
      ],
    );
  }
}
