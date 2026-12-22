import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class ProfileSectionCard extends StatelessWidget {
  const ProfileSectionCard({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final BorderRadius radius = BorderRadius.circular(AppSpacing.cardRadius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: AppSpacing.sm),
          child: Text(
            title.toUpperCase(),
            style: AppTextStyles.sectionHeader.copyWith(
              color: palette.sectionLabel,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: radius,
            border: Border.all(color: palette.cardBorder, width: 1),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  for (int i = 0; i < children.length; i++) ...[
                    children[i],
                    if (i < children.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: palette.cardDivider,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
