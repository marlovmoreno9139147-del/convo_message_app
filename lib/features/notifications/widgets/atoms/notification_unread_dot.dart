import 'package:flutter/material.dart';

import '../../../../core/theme/convo_palette.dart';

class NotificationUnreadDot extends StatelessWidget {
  const NotificationUnreadDot({
    super.key,
    this.size = 8,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.primary,
        shape: BoxShape.circle,
      ),
    );
  }
}
