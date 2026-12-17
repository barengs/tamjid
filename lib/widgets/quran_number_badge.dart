import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Pembungkus nomor bergaya ornamen bintang segi delapan (Rub el Hizb) mushaf Al-Qur'an.
class QuranNumberBadge extends StatelessWidget {
  final int? number;
  final String? text;
  final double size;
  final bool isInverted;
  final Color? accentColor;

  const QuranNumberBadge({
    super.key,
    this.number,
    this.text,
    this.size = 36,
    this.isInverted = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final label = text ?? (number != null ? '$number' : '');
    final baseColor = accentColor ?? AppTheme.emerald700;
    final strokeColor = isInverted ? Colors.white : baseColor;
    final fillColor = isInverted
        ? Colors.white.withValues(alpha: 0.16)
        : AppTheme.emerald50;
    final innerRingColor = isInverted
        ? Colors.white.withValues(alpha: 0.45)
        : baseColor.withValues(alpha: 0.3);
    final labelColor = isInverted ? Colors.white : AppTheme.emerald900;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _QuranStarFramePainter(
          strokeColor: strokeColor,
          fillColor: fillColor,
          innerRingColor: innerRingColor,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(size * 0.23),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: size * 0.34,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  color: labelColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuranStarFramePainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;
  final Color innerRingColor;

  const _QuranStarFramePainter({
    required this.strokeColor,
    required this.fillColor,
    required this.innerRingColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final side = size.shortestSide * 0.66;
    final half = side / 2;

    final squareA = Path()
      ..addRect(Rect.fromCenter(center: center, width: side, height: side));

    final squareB = Path();
    final cos45 = math.cos(math.pi / 4);
    final sin45 = math.sin(math.pi / 4);
    final corners = [
      Offset(-half, -half),
      Offset(half, -half),
      Offset(half, half),
      Offset(-half, half),
    ];
    for (var i = 0; i < corners.length; i++) {
      final p = corners[i];
      final rx = p.dx * cos45 - p.dy * sin45 + center.dx;
      final ry = p.dx * sin45 + p.dy * cos45 + center.dy;
      if (i == 0) {
        squareB.moveTo(rx, ry);
      } else {
        squareB.lineTo(rx, ry);
      }
    }
    squareB.close();

    final starPath = Path.combine(PathOperation.union, squareA, squareB);

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.045).clamp(1.2, 2.0)
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(starPath, fillPaint);
    canvas.drawPath(starPath, strokePaint);

    // Lingkaran tipis di bagian dalam seperti bingkai nomor ayat mushaf
    final innerPaint = Paint()
      ..color = innerRingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    canvas.drawCircle(center, size.shortestSide * 0.30, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _QuranStarFramePainter oldDelegate) {
    return oldDelegate.strokeColor != strokeColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.innerRingColor != innerRingColor;
  }
}
