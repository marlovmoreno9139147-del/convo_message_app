import 'package:flutter/material.dart';

class AttachmentActionIcon extends StatelessWidget {
  const AttachmentActionIcon({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.size = 44,
    this.iconSize = 21,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Center(
        child: Icon(icon, size: iconSize, color: iconColor),
      ),
    );
  }
}
