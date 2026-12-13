import 'dart:math' as math;

import 'course.dart';
import 'geo_point.dart';
import 'penalty.dart';

/// Wo der Abschlag gelandet ist: auf dem Fairway, links oder rechts.
///
/// Auf einer Fairway-Fläche (oder dem Grün) = getroffen. Sonst entscheidet
/// die Seite der Lochlinie: Man schaut vom Abschlag Richtung Grün.
/// `null`, wenn OSM in der Nähe gar kein Fairway kennt: Dann wissen wir es
/// nicht und lassen die Eingabe in Ruhe.
Fairway? fairwayFor(
  CourseHole hole,
  GeoPoint landing,
  List<MapFeature> features,
) {
  if (hole.line.length < 2) return null;
  final fairways = [
    for (final f in features)
      if (f.kind == FeatureKind.fairway && f.rings.isNotEmpty) f,
  ];
  // Nah = innerhalb der Fläche oder nah an ihrem Rand (an einer Kante,
  // nicht nur an einem Eckpunkt: Lange Fairways haben oft Ecken, die
  // weit auseinanderliegen).
  final near = fairways.any(
    (f) =>
        containsPoint(f.rings.first, landing) ||
        _distanceToRing(f.rings.first, landing) <= _nearMeters,
  );
  if (!near) return null;

  for (final f in features) {
    if (f.kind != FeatureKind.fairway && f.kind != FeatureKind.green) continue;
    if (f.rings.isEmpty || !containsPoint(f.rings.first, landing)) continue;
    // Weitere Ringe sind Aussparungen, z. B. ein Bunker im Fairway.
    final inHole = f.rings.skip(1).any((r) => containsPoint(r, landing));
    if (!inHole) return Fairway.hit;
  }
  return _side(hole.line, landing);
}

/// Kürzester Abstand in Metern von [p] zum Rand [ring] (zu einer Kante).
double _distanceToRing(List<GeoPoint> ring, GeoPoint p) {
  const m = 111195.0;
  final k = math.cos(p.lat * math.pi / 180);
  (double, double) xy(GeoPoint q) =>
      ((q.lon - p.lon) * k * m, (q.lat - p.lat) * m);
  var best = double.infinity;
  for (var i = 0; i < ring.length; i++) {
    final (ax, ay) = xy(ring[i]);
    final (bx, by) = xy(ring[(i + 1) % ring.length]);
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0 ? 0.0 : ((-ax) * dx + (-ay) * dy) / len2;
    final c = t.clamp(0.0, 1.0);
    final qx = ax + c * dx, qy = ay + c * dy;
    best = math.min(best, math.sqrt(qx * qx + qy * qy));
  }
  return best;
}

/// So nah muss ein Fairway sein, damit wir den Daten trauen.
const _nearMeters = 120.0;

Fairway _side(List<GeoPoint> line, GeoPoint p) {
  // Lokale Ebene in Metern um p: x nach Osten, y nach Norden.
  const m = 111195.0;
  final k = math.cos(p.lat * math.pi / 180);
  (double, double) xy(GeoPoint q) =>
      ((q.lon - p.lon) * k * m, (q.lat - p.lat) * m);

  // Das Linienstück, das p am nächsten ist.
  var best = double.infinity;
  var cross = 0.0;
  for (var i = 0; i + 1 < line.length; i++) {
    final (ax, ay) = xy(line[i]);
    final (bx, by) = xy(line[i + 1]);
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0 ? 0.0 : ((-ax) * dx + (-ay) * dy) / len2;
    final c = t.clamp(0.0, 1.0);
    final qx = ax + c * dx, qy = ay + c * dy;
    final d = qx * qx + qy * qy;
    if (d < best) {
      best = d;
      // Kreuzprodukt Richtung × (p − a): positiv = p liegt links.
      cross = dx * (-ay) - dy * (-ax);
    }
  }
  return cross > 0 ? Fairway.left : Fairway.right;
}
