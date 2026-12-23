import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/convo_palette.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.size,
    this.imageUrl,
    this.imageBytes,
    this.badge,
    this.badgeRight = -1,
    this.badgeBottom = -1,
    this.onTap,
  });

  final double size;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final Widget? badge;
  final double badgeRight;
  final double badgeBottom;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasBytes = imageBytes != null && imageBytes!.isNotEmpty;
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    Widget? imageWidget;
    if (hasBytes) {
      imageWidget = Image.memory(
        imageBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else if (hasImage) {
      imageWidget = Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    Widget circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.searchFill,
      ),
      clipBehavior: Clip.antiAlias,
      child: imageWidget,
    );

    if (badge != null) {
      circle = Stack(
        clipBehavior: Clip.none,
        children: [
          circle,
          Positioned(right: badgeRight, bottom: badgeBottom, child: badge!),
        ],
      );
    }

    if (onTap == null) return circle;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: circle,
    );
  }
}