import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Google's four-colour "G" mark, drawn in code (no image asset or package needed).
/// Use it as-is on sign-in buttons, per Google's branding guidelines.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: size, child: const CustomPaint(painter: _GoogleLogoPainter()));
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  static double _rad(double degrees) => degrees * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.2;
    final center = Offset(size.width / 2, size.height / 2);
    final ring = Rect.fromCircle(center: center, radius: (s - stroke) / 2);

    // Angles are clockwise from 3 o'clock. The opening of the G is at the upper right.
    void arc(Color color, double from, double to) {
      canvas.drawArc(
        ring,
        _rad(from),
        _rad(to - from),
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
    }

    arc(_blue, -2, 45);
    arc(_green, 45, 150);
    arc(_yellow, 150, 212);
    arc(_red, 212, 318);

    // The blue crossbar, from the middle out to the right edge of the ring.
    canvas.drawRect(
      Rect.fromLTRB(center.dx - s * 0.02, center.dy - stroke / 2, center.dx + s / 2, center.dy + stroke / 2),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
