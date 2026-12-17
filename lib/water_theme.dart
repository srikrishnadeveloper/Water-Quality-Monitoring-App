import 'dart:math' as math;
import 'package:flutter/material.dart';

class WaterColors {
  static const abyss = Color(0xFFF3F8F9);
  static const deep = Color(0xFFDCEFF2);
  static const panel = Color(0xFFFFFFFF);
  static const panelSoft = Color(0xFFEDF7F8);
  static const inputFill = Color(0xFFF8FCFC);
  static const line = Color(0xFFB9D6DC);
  static const aqua = Color(0xFF087987);
  static const blue = Color(0xFF2F6F9F);
  static const amber = Color(0xFFA76412);
  static const coral = Color(0xFFB83A32);
  static const green = Color(0xFF237655);
  static const ink = Color(0xFF12313A);
  static const muted = Color(0xFF55737C);
  static const dim = Color(0xFF78909A);
  static const onAccent = Color(0xFFFFFFFF);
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
      color: WaterColors.panel,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: borderColor ?? WaterColors.line.withOpacity(0.7)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF12313A).withOpacity(0.07),
          blurRadius: 18,
          offset: const Offset(0, 8),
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
