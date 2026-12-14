import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Piccola TV CRT sorridente: usa i colori del tema, come le altre icone.
class CrtSmiley extends StatelessWidget {
  final double size;
  const CrtSmiley({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      size: Size.square(size),
      painter: _CrtPainter(
        primary: scheme.primary,
        secondary: scheme.tertiary,
        screen: scheme.surface,
        dark: Theme.of(context).brightness == Brightness.dark,
      ),
    );
  }
}

class _CrtPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final Color screen;
  final bool dark;

  _CrtPainter({
    required this.primary,
    required this.secondary,
    required this.screen,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = w * 0.055;

    // Antenna.
    final antennaPaint = Paint()
      ..color = primary.withValues(alpha: 0.9)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final leftTip = Offset(w * 0.30, h * 0.06);
    final rightTip = Offset(w * 0.70, h * 0.06);
    canvas.drawLine(Offset(w * 0.42, h * 0.22), leftTip, antennaPaint);
    canvas.drawLine(Offset(w * 0.58, h * 0.22), rightTip, antennaPaint);
    canvas.drawCircle(leftTip, w * 0.045, Paint()..color = secondary);
    canvas.drawCircle(rightTip, w * 0.045, Paint()..color = secondary);

    // Corpo della TV.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.05, h * 0.20, w * 0.90, h * 0.72),
      Radius.circular(w * 0.14),
    );
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary.withValues(alpha: 0.95),
          secondary.withValues(alpha: 0.95),
        ],
      ).createShader(body.outerRect);
    canvas.drawRRect(body, bodyPaint);

    // Schermo.
    final screenRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, h * 0.30, w * 0.54, h * 0.48),
      Radius.circular(w * 0.09),
    );
    canvas.drawRRect(
      screenRect,
      Paint()..color = dark ? const Color(0xFF10142B) : const Color(0xFFF5F8FF),
    );
    canvas.drawRRect(
      screenRect,
      Paint()
        ..color = Colors.white.withValues(alpha: dark ? 0.22 : 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.02,
    );

    // Occhi.
    final eyePaint = Paint()..color = dark ? Colors.white : const Color(0xFF24305E);
    canvas.drawCircle(Offset(w * 0.29, h * 0.45), w * 0.035, eyePaint);
    canvas.drawCircle(Offset(w * 0.56, h * 0.45), w * 0.035, eyePaint);

    // Sorriso.
    final smilePaint = Paint()
      ..color = dark ? Colors.white : const Color(0xFF24305E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromLTRB(w * 0.25, h * 0.40, w * 0.60, h * 0.64),
      0.25,
      math.pi - 0.5,
      false,
      smilePaint,
    );

    // Manopole.
    final knobPaint = Paint()..color = Colors.white.withValues(alpha: 0.78);
    canvas.drawCircle(Offset(w * 0.80, h * 0.43), w * 0.045, knobPaint);
    canvas.drawCircle(Offset(w * 0.80, h * 0.58), w * 0.045, knobPaint);
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.72),
      w * 0.028,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _CrtPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.dark != dark;
}
