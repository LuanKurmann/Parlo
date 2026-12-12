import 'dart:math';

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';

/// Farben der Kartenelemente, angelehnt an den Prototyp.
const featureColors = {
  FeatureKind.woods: Color(0xFF2F6B34),
  FeatureKind.scrub: Color(0xFF4E8A45),
  FeatureKind.wetland: Color(0xFF6FA07E),
  FeatureKind.rough: Color(0xFF4F9142),
  FeatureKind.drivingRange: Color(0xFF6CAF58),
  FeatureKind.fairway: Color(0xFF6CB653),
  FeatureKind.tee: Color(0xFF86C96C),
  FeatureKind.green: Color(0xFF9BDB7E),
  FeatureKind.bunker: Color(0xFFEAD9A8),
  FeatureKind.water: Color(0xFF3B8FD0),
  FeatureKind.building: Color(0xFFB9B2A4),
  FeatureKind.outOfBounds: Color(0xFFFFFFFF),
  FeatureKind.stream: Color(0xFF3B8FD0),
  FeatureKind.road: Color(0xFFD9D4C7),
  FeatureKind.path: Color(0xFFC9BC97),
  FeatureKind.treeRow: Color(0xFF285E2C),
  FeatureKind.tree: Color(0xFF285E2C),
  FeatureKind.pin: Color(0xFFC6F26B),
};

/// Grundfarbe (Gras) unter allem.
const _grass = Color(0xFF3F7E3B);

/// Übersicht einer Anlage: alle Elemente, eingepasst in den Umriss von
/// [focus] (z. B. dem gewählten Platz).
class CourseOverview extends StatelessWidget {
  const CourseOverview({super.key, required this.course, required this.focus});

  final CourseDetails course;
  final List<GeoPoint> focus;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Übersichtskarte von ${course.name}',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: ColoredBox(
          color: _grass,
          // RepaintBoundary: Die Zeichnung ist aufwendig (Tausende Punkte)
          // und ändert sich selten. Flutter merkt sie sich als Bild.
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _OverviewPainter(course, focus),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewPainter extends CustomPainter {
  _OverviewPainter(this.course, this.focus);

  final CourseDetails course;
  final List<GeoPoint> focus;

  @override
  void paint(Canvas canvas, Size size) {
    if (focus.isEmpty) return;
    // Umrechnung Grad -> Pixel. Über kurze Strecken darf man die Erde als
    // flach ansehen; die Länge wird mit cos(Breite) gestaucht, sonst
    // wäre die Karte in der Schweiz um 30 % zu breit.
    final lat0 = focus.first.lat * pi / 180;
    final k = cos(lat0);
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final p in focus) {
      final x = p.lon * k, y = -p.lat;
      minX = min(minX, x);
      maxX = max(maxX, x);
      minY = min(minY, y);
      maxY = max(maxY, y);
    }
    const margin = 12.0;
    final scale = min(
      (size.width - 2 * margin) / (maxX - minX),
      (size.height - 2 * margin) / (maxY - minY),
    );
    // Mittig ausrichten.
    final dx = (size.width - (maxX - minX) * scale) / 2;
    final dy = (size.height - (maxY - minY) * scale) / 2;
    Offset toScreen(GeoPoint p) =>
        Offset((p.lon * k - minX) * scale + dx, (-p.lat - minY) * scale + dy);

    // Meter pro Pixel, damit Linien und Bäume eine echte Grösse haben.
    final metersPerPixel = 111320 / scale;
    double px(double meters) => max(meters / metersPerPixel, 0.6);

    for (final f in course.features) {
      final color = featureColors[f.kind]!;
      switch (f.kind) {
        case FeatureKind.tree:
          canvas.drawCircle(
            toScreen(f.rings.first.first),
            px(4),
            Paint()..color = color,
          );
        case FeatureKind.pin:
          break; // in der Übersicht zu klein
        case FeatureKind.stream ||
            FeatureKind.road ||
            FeatureKind.path ||
            FeatureKind.treeRow ||
            FeatureKind.outOfBounds:
          final width = switch (f.kind) {
            FeatureKind.road => 5.0,
            FeatureKind.treeRow => 7.0,
            _ => 2.5,
          };
          for (final ring in f.rings) {
            canvas.drawPath(
              _path(ring, toScreen, close: false),
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = px(width)
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round,
            );
          }
        default:
          // Flächen. evenOdd: innere Ringe (z. B. Inseln) bleiben frei.
          final path = Path()..fillType = PathFillType.evenOdd;
          for (final ring in f.rings) {
            path.addPath(_path(ring, toScreen, close: true), Offset.zero);
          }
          canvas.drawPath(path, Paint()..color = color);
      }
    }
  }

  Path _path(
    List<GeoPoint> ring,
    Offset Function(GeoPoint) toScreen, {
    required bool close,
  }) {
    final path = Path();
    for (final (i, p) in ring.indexed) {
      final o = toScreen(p);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    if (close) path.close();
    return path;
  }

  @override
  bool shouldRepaint(_OverviewPainter old) =>
      old.course != course || old.focus != focus;
}
