import 'package:flutter/material.dart';

import '../../../../../core/theme/convo_palette.dart';

class GroupSelectionCheckbox extends StatelessWidget {
  const GroupSelectionCheckbox({
    super.key,
    required this.isSelected,
    this.size = 24,
  });

  final bool isSelected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeBg = context.isDarkMode
        ? const Color(0xFF93B4FF)
        : palette.primary;
    final checkColor = context.isDarkMode
        ? const Color(0xFF0F172A)
        : Colors.white;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isSelected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: isSelected ? activeBg : palette.inputBorder,
          width: 1.6,
        ),
      ),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 140),
        scale: isSelected ? 1.0 : 0.0,
        child: Icon(
          Icons.check_rounded,
          size: size * 0.68,
          color: checkColor,
        ),
      ),
    );
  }
}
