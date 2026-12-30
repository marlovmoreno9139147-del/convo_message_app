import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/convo_palette.dart';

class AiAvatar extends StatelessWidget {
  const AiAvatar({super.key, this.size = 38, this.showGlow = false});

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.isDarkMode ? const Color(0xFF162032) : Colors.white,
        border: Border.all(
          color: palette.primary.withValues(
            alpha: context.isDarkMode ? 0.55 : 0.35,
          ),
          width: size >= 52 ? 2.0 : 1.3,
        ),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.30),
                  blurRadius: 18,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Image.asset(AppAssets.logo, fit: BoxFit.contain),
    );
  }
}
