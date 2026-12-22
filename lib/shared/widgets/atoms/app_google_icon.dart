import 'dart:math' as math;

import 'package:flutter/material.dart';

class AppGoogleIcon extends StatelessWidget {
  const AppGoogleIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  static double _deg(double degrees) => degrees * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outerRadius = side * 0.48;
    final double strokeWidth = side * 0.21;
    final double arcRadius = outerRadius - strokeWidth / 2;
    final Rect arcRect = Rect.fromCircle(center: center, radius: arcRadius);

    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: outerRadius)),
    );

    // Yellow (left)
    canvas.drawArc(
      arcRect,
      _deg(145),
      _deg(72),
      false,
      stroke(const Color(0xFFFBBC05)),
    );
    // Red (top)
    canvas.drawArc(
      arcRect,
      _deg(215),
      _deg(100),
      false,
      stroke(const Color(0xFFEA4335)),
    );
    // Green (bottom)
    canvas.drawArc(
      arcRect,
      _deg(45),
      _deg(102),
      false,
      stroke(const Color(0xFF34A853)),
    );
    // Blue (bottom-right)
    canvas.drawArc(
      arcRect,
      _deg(-10),
      _deg(57),
      false,
      stroke(const Color(0xFF4285F4)),
    );

    // Blue crossbar
    final Rect barRect = Rect.fromLTWH(
      center.dx - side * 0.01,
      center.dy - strokeWidth * 0.48,
      outerRadius + side * 0.02,
      strokeWidth * 0.96,
    );
    canvas.drawRect(barRect, Paint()..color = const Color(0xFF4285F4));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
