import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Atom: translucent caption pill displayed over a story image.
class StoryCaptionPill extends StatelessWidget {
  const StoryCaptionPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        trimmed,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyMedium.copyWith(
          color: Colors.white,
          height: 1.38,
        ),
      ),
    );
  }
}
