import 'package:flutter/material.dart';

import 'package:convo/core/theme/convo_palette.dart';

class LinkFaviconBox extends StatelessWidget {
  const LinkFaviconBox({super.key, this.onDarkSurface = false, this.size = 20});

  final bool onDarkSurface;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDarkSurface
            ? Colors.white.withValues(alpha: 0.2)
            : palette.badgeBg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Icon(
        Icons.link_rounded,
        size: size * 0.65,
        color: onDarkSurface ? Colors.white : palette.link,
      ),
    );
  }
}
