import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/progress.dart';
import '../theme/app_colors.dart';

/// Rundes Abzeichen: grün gefüllt, wenn verdient, sonst gestrichelter Kreis.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({super.key, required this.badge, this.size = 72});

  final Achievement badge;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glyph = Text(
      badge.glyph,
      style: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: badge.earned ? Colors.white : AppColors.textSubtle,
      ),
    );

    if (badge.earned) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.green,
          shape: BoxShape.circle,
        ),
        child: glyph,
      );
    }
    return CustomPaint(
      painter: const _DashedCirclePainter(),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(child: glyph),
      ),
    );
  }
}

/// Zeichnet einen gestrichelten Kreis aus vielen kurzen Bogenstücken.
class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter();

  static const _dashes = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.borderMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // Rechteck, in das der Kreis passt; 1 px nach innen wegen der Strichbreite.
    final rect = (Offset.zero & size).deflate(1);
    const step = 2 * math.pi / _dashes; // Winkel pro Strich + Lücke
    for (var i = 0; i < _dashes; i++) {
      // drawArc(Rechteck, Startwinkel, Länge, ...) in Bogenmass.
      canvas.drawArc(rect, i * step, step * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => false;
}
