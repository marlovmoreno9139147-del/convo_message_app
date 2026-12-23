import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/convo_palette.dart';

class AppBrandMark extends StatelessWidget {
  const AppBrandMark({
    super.key,
    this.logoSize = AppSpacing.logoSize,
    this.showWordmark = true,
  });

  final double logoSize;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AppAssets.logo,
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Text(
            'Convo',
            style: AppTextStyles.brandWordmark.copyWith(
              color: palette.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}