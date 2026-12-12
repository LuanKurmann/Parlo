import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';
import 'hole_projection.dart';
import 'map_painting.dart';

/// Karte eines Lochs: Abschlag unten, Grün oben, mit allen Elementen aus
/// OpenStreetMap und (falls bekannt) der eigenen Position.
class HoleMap extends StatelessWidget {
  const HoleMap({
    super.key,
    required this.course,
    required this.hole,
    this.position,
  });

  final CourseDetails course;

  /// Muss eine Spiellinie haben ([CourseHole.hasLine]).
  final CourseHole hole;
  final GeoPoint? position;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Karte von Loch ${hole.number}',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: mapGrass,
          // LayoutBuilder verrät die verfügbare Grösse schon beim Bauen.
          // Die Projektion brauchen beide Ebenen (und später das Antippen).
          child: LayoutBuilder(
            builder: (context, constraints) {
              final projection = HoleProjection.fit(
                line: hole.line,
                size: constraints.biggest,
                topPadding: 28, // Fahne
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Ebene 1: Platz. Ändert sich nur beim Lochwechsel.
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _HolePainter(course, hole, projection),
                    ),
                  ),
                  // Ebene 2: eigene Position. Ändert sich laufend.
                  CustomPaint(painter: _PositionPainter(position, projection)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HolePainter extends CustomPainter {
  _HolePainter(this.course, this.hole, this.projection);

  final CourseDetails course;
  final CourseHole hole;
  final HoleProjection projection;

  @override
  void paint(Canvas canvas, Size size) {
    final toScreen = projection.toScreen;
    paintFeatures(canvas, course.features, toScreen, projection.pixelsPerMeter);

    // Spiellinie gestrichelt.
    final line = pathThrough(hole.line, toScreen);
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final metric in line.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 2), dash);
      }
    }

    // Abschlag: kleines Rechteck.
    final tee = toScreen(hole.tee);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: tee, width: 22, height: 11),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF15803D),
    );

    // Fahne auf dem Grün.
    final pin = toScreen(hole.green);
    final white = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(pin, pin.translate(0, -24), white);
    canvas.drawPath(
      Path()
        ..moveTo(pin.dx, pin.dy - 24)
        ..lineTo(pin.dx + 14, pin.dy - 19)
        ..lineTo(pin.dx, pin.dy - 14)
        ..close(),
      Paint()..color = const Color(0xFFC6F26B),
    );
    canvas.drawCircle(pin, 3, white);
  }

  @override
  bool shouldRepaint(_HolePainter old) =>
      old.course != course ||
      old.hole != hole ||
      old.projection.pixelsPerMeter != projection.pixelsPerMeter;
}

class _PositionPainter extends CustomPainter {
  _PositionPainter(this.position, this.projection);

  final GeoPoint? position;
  final HoleProjection projection;

  @override
  void paint(Canvas canvas, Size size) {
    final position = this.position;
    if (position == null) return;
    final p = projection.toScreen(position);
    // Weit ausserhalb der Karte (z. B. auf einem anderen Loch): nichts.
    if (!(Offset.zero & size).inflate(8).contains(p)) return;
    canvas.drawCircle(p, 13, Paint()..color = const Color(0x332F7BF6));
    canvas.drawCircle(p, 8, Paint()..color = Colors.white);
    canvas.drawCircle(p, 5.5, Paint()..color = const Color(0xFF2F7BF6));
  }

  @override
  bool shouldRepaint(_PositionPainter old) => old.position != position;
}
