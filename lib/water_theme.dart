import 'dart:math' as math;
import 'package:flutter/material.dart';

class WaterColors {
  static const abyss = Color(0xFF061F28);
  static const deep = Color(0xFF0A303B);
  static const panel = Color(0xFF0D3A45);
  static const panelSoft = Color(0xFF124550);
  static const line = Color(0xFF2A6873);
  static const aqua = Color(0xFF4BDACE);
  static const blue = Color(0xFF55A9E8);
  static const amber = Color(0xFFF0B95B);
  static const coral = Color(0xFFF06B64);
  static const green = Color(0xFF62D39A);
  static const ink = Color(0xFFEAF8F7);
  static const muted = Color(0xFF9DBEC2);
  static const dim = Color(0xFF6F969D);
}

class WaterContours extends StatelessWidget {
  final Color color;
  final double opacity;

  const WaterContours({super.key, required this.color, this.opacity = 0.28});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ContourPainter(color, opacity));
  }
}

class _ContourPainter extends CustomPainter {
  final Color color;
  final double opacity;
  _ContourPainter(this.color, this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var ring = 0; ring < 7; ring++) {
      final path = Path();
      final cx = size.width * (0.68 + ring * 0.015);
      final cy = size.height * (0.28 + ring * 0.035);
      final rx = 44.0 + ring * 34.0;
      final ry = 25.0 + ring * 23.0;
      for (var step = 0; step <= 40; step++) {
        final angle = step / 40 * math.pi * 2;
        final wobble = math.sin(angle * 3 + ring * 0.8) * 8 + math.cos(angle * 5) * 3;
        final x = cx + math.cos(angle) * (rx + wobble);
        final y = cy + math.sin(angle) * (ry + wobble * 0.45);
        if (step == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }

    final innerSamplePaint = Paint()
      ..color = color.withOpacity(opacity + 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outerSamplePaint = Paint()
      ..color = color.withOpacity(opacity * 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final point in [
      Offset(size.width * 0.2, size.height * 0.72),
      Offset(size.width * 0.76, size.height * 0.2),
      Offset(size.width * 0.58, size.height * 0.82),
    ]) {
      canvas.drawCircle(point, 5, innerSamplePaint);
      canvas.drawCircle(point, 13, outerSamplePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ContourPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}

Widget waterPanel({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  Color? borderColor,
}) {
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      color: WaterColors.panel.withOpacity(0.88),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: borderColor ?? WaterColors.line.withOpacity(0.7)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.24),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ],
    ),
    child: child,
  );
}

Widget waterEyebrow(String text, [Color color = WaterColors.aqua]) {
  return Text(
    text.toUpperCase(),
    style: TextStyle(
      color: color,
      fontSize: 11.5,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.9,
    ),
  );
}
