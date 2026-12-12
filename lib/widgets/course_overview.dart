import 'dart:math';

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';
import 'aerial_layer.dart';
import 'map_painting.dart';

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
          color: mapGrass,
          // RepaintBoundary: Die Zeichnung ist aufwendig (Tausende Punkte)
          // und ändert sich selten. Flutter merkt sie sich als Bild.
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: _OverviewPainter(course, focus),
                  size: Size.infinite,
                ),
              ),
              const Positioned(
                left: 12,
                bottom: 10,
                child: MapAttribution(aerial: false),
              ),
            ],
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

    // 1 Grad Breite ≈ 111 320 m.
    paintFeatures(canvas, course.features, toScreen, scale / 111320);
  }

  @override
  bool shouldRepaint(_OverviewPainter old) =>
      old.course != course || old.focus != focus;
}
