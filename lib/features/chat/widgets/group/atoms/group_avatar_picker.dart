import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../../core/theme/convo_palette.dart';

class GroupAvatarPicker extends StatelessWidget {
  const GroupAvatarPicker({
    super.key,
    this.imageBytes,
    required this.onTap,
    this.size = 58,
  });

  final Uint8List? imageBytes;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasBytes = imageBytes != null && imageBytes!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.inputFill,
              border: Border.all(
                color: hasBytes ? palette.primary : palette.inputBorder,
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasBytes
                ? Image.memory(
                    imageBytes!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.groups_rounded,
                      size: size * 0.46,
                      color: palette.textMuted,
                    ),
                  )
                : Icon(
                    Icons.groups_rounded,
                    size: size * 0.46,
                    color: palette.textMuted,
                  ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.primary,
                shape: BoxShape.circle,
                border: Border.all(color: palette.background, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 11,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
