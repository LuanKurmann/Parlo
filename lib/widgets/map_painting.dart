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
const mapGrass = Color(0xFF3F7E3B);

/// Zeichnet alle [features] (ausser Fahnen) auf [canvas].
///
/// [toScreen] rechnet einen GPS-Punkt in Pixel um, [pixelsPerMeter] sagt,
/// wie gross ein Meter gerade ist: Bäume, Bäche und Wege haben so eine
/// echte Grösse, egal wie weit hineingezoomt ist.
void paintFeatures(
  Canvas canvas,
  List<MapFeature> features,
  Offset Function(GeoPoint) toScreen,
  double pixelsPerMeter,
) {
  double px(double meters) => max(meters * pixelsPerMeter, 0.6);

  for (final f in features) {
    final color = featureColors[f.kind]!;
    switch (f.kind) {
      case FeatureKind.tree:
        canvas.drawCircle(
          toScreen(f.rings.first.first),
          px(4),
          Paint()..color = color,
        );
      case FeatureKind.pin:
        break; // Fahnen zeichnet jede Karte selbst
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
            pathThrough(ring, toScreen),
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
          path.addPath(pathThrough(ring, toScreen, close: true), Offset.zero);
        }
        canvas.drawPath(path, Paint()..color = color);
    }
  }
}

/// Ein Pfad durch alle [points], optional geschlossen.
Path pathThrough(
  List<GeoPoint> points,
  Offset Function(GeoPoint) toScreen, {
  bool close = false,
}) {
  final path = Path();
  for (final (i, p) in points.indexed) {
    final o = toScreen(p);
    i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
  }
  if (close) path.close();
  return path;
}
