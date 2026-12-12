import 'dart:math';

import 'course.dart';
import 'geo_point.dart';

/// Ein Grün: Mitte und (falls in OSM vorhanden) sein Umriss.
class Green {
  const Green({required this.center, this.outline = const []});

  /// Mitte bzw. Fahne: das Ende der Spiellinie des Lochs.
  final GeoPoint center;

  /// Rand des Grüns. Leer, wenn OSM keinen hat.
  final List<GeoPoint> outline;

  /// Liegt [p] auf dem Grün? Ohne Umriss: höchstens 10 m von der Mitte.
  bool contains(GeoPoint p) => outline.length > 2
      ? containsPoint(outline, p)
      : p.distanceTo(center) <= 10;

  /// Distanzen in Metern von [from] zu Grünanfang, Mitte und Grünende.
  ///
  /// Vorne = nächster Punkt des Rands, hinten = weitester. Das stimmt
  /// genau, wenn man ungefähr aufs Grün zu spielt (der Normalfall). Ohne
  /// Umriss gibt es nur die Mitte.
  ({int? front, int center, int? back}) distancesFrom(GeoPoint from) {
    final center = from.distanceTo(this.center).round();
    if (outline.isEmpty) return (front: null, center: center, back: null);
    final edge = [for (final p in outline) from.distanceTo(p)];
    return (
      // min/max mit der Mitte vergleichen: Steht man auf dem Grün,
      // wäre "vorne" sonst ein Punkt hinter einem.
      front: min(edge.reduce(min).round(), center),
      center: center,
      back: max(edge.reduce(max).round(), center),
    );
  }
}

/// Grüns pro Lochnummer für einen Platz. Löcher ohne Spiellinie (von
/// Hand ergänzt) fehlen in der Map.
Map<int, Green> greensFor(CourseDetails course, CourseLayout layout) {
  final outlines = [
    for (final f in course.features)
      if (f.kind == FeatureKind.green && f.rings.first.length > 2)
        f.rings.first,
  ];
  return {
    for (final hole in layout.holes)
      if (hole.hasLine)
        hole.number: Green(
          center: hole.green,
          outline: _outlineFor(hole.green, outlines),
        ),
  };
}

/// Der Umriss, in dem [center] liegt. Liegt der Punkt knapp daneben
/// (Daten ungenau), der nächste Umriss innerhalb von 25 m.
List<GeoPoint> _outlineFor(GeoPoint center, List<List<GeoPoint>> outlines) {
  for (final o in outlines) {
    if (containsPoint(o, center)) return o;
  }
  List<GeoPoint>? best;
  var bestDistance = 25.0;
  for (final o in outlines) {
    final d = o.map(center.distanceTo).reduce(min);
    if (d < bestDistance) {
      bestDistance = d;
      best = o;
    }
  }
  return best ?? const [];
}
