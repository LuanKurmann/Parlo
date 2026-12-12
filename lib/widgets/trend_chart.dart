import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Einfaches Liniendiagramm wie im Prototyp: drei graue Hilfslinien,
/// eine grüne Linie durch die Werte, der letzte Punkt in Limette.
///
/// Grössere Werte liegen oben. Bei "Schläge zum Par" heisst das:
/// geht die Linie nach unten, wirst du besser.
class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.values, this.height = 76});

  final List<int> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    // CustomPaint gibt uns eine Leinwand (Canvas), auf die der Painter zeichnet.
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _TrendPainter(values)),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values);

  final List<int> values;

  // Platz am Rand, damit dicke Linie und Punkt nicht abgeschnitten werden.
  static const _inset = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final top = _inset;
    final bottom = size.height - _inset;

    final grid = Paint()
      ..color = AppColors.surfaceMuted
      ..strokeWidth = 2;
    for (final y in [top, (top + bottom) / 2, bottom]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    if (values.isEmpty) return;

    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    // Sind alle Werte gleich, wäre hi - lo = 0 (Division durch null).
    // Dann zeichnen wir die Linie einfach in der Mitte.
    final range = hi - lo;

    Offset point(int i) {
      final x = values.length == 1
          ? size.width / 2
          : _inset + i * (size.width - 2 * _inset) / (values.length - 1);
      final y = range == 0
          ? (top + bottom) / 2
          // Koordinaten wachsen nach unten, deshalb "bottom minus".
          : bottom - (values[i] - lo) / range * (bottom - top);
      return Offset(x, y);
    }

    final path = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final last = point(values.length - 1);
    canvas.drawCircle(last, 8, Paint()..color = Colors.white);
    canvas.drawCircle(last, 5.5, Paint()..color = AppColors.lime);
  }

  // Nur neu zeichnen, wenn sich die Werte geändert haben.
  // listEquals vergleicht den Inhalt; == würde nur prüfen,
  // ob es dasselbe Listen-Objekt ist.
  @override
  bool shouldRepaint(_TrendPainter old) => !listEquals(old.values, values);
}
