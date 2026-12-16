import 'dart:math';

import 'course.dart';
import 'geo_point.dart';

/// Weiter als das vom Anfang der Spiellinie liegt kein Abschlag dieses
/// Lochs. Die Abschläge eines Lochs liegen meist innerhalb von 100 m.
const teeSearchRadius = 150.0;

/// Ohne Abschlagflächen in OSM: so nahe am Anfang der Linie zählt eine
/// Position als „auf dem Abschlag“.
const _nearLineStart = 30.0;

/// GPS ist auf ein paar Meter ungenau: so nahe an einer Abschlagfläche
/// zählt noch als darauf.
const _gpsSlack = 8.0;

/// Steht man bei [position] auf einem Abschlag von Loch [hole]? Dann die
/// Stelle des Abschlags, sonst null.
///
/// - Hat das Loch Abschlagflächen in OSM: Mitte der Fläche, auf (oder
///   knapp neben) der man steht. Die Mitte statt der GPS-Position, damit
///   ein GPS-Zittern die gemerkte Lage nicht verschiebt.
/// - Sonst: die Position selbst, wenn sie nahe am Anfang der Linie liegt.
///
/// Welche Fläche zu welchem Loch gehört, sagt OSM nicht: Eine Fläche
/// gehört zum Loch, dessen Linie am nächsten bei ihr beginnt ([holes]
/// sind alle Löcher des Platzes). So zählt der Abschlag des Nachbarlochs
/// nicht.
GeoPoint? teeSpot(
  GeoPoint position,
  CourseHole hole,
  List<CourseHole> holes,
  List<MapFeature> features,
) {
  if (!hole.hasLine) return null;
  if (position.distanceTo(hole.tee) > teeSearchRadius) return null;

  final areas = [
    for (final f in features)
      if (f.kind == FeatureKind.tee && f.rings.isNotEmpty) f.rings.first,
  ].where((ring) => _belongsTo(centroid(ring), hole, holes)).toList();

  if (areas.isEmpty) {
    return position.distanceTo(hole.tee) <= _nearLineStart ? position : null;
  }
  for (final ring in areas) {
    if (containsPoint(ring, position) || _nearEdge(ring, position)) {
      return centroid(ring);
    }
  }
  return null;
}

/// Beim Setzen von Hand: Liegt [p] auf (oder knapp neben) einer
/// Abschlagfläche aus OSM, deren Mitte; sonst [p] selbst. So „rastet“ der
/// Abschlag ein, auch wenn der Finger nicht genau trifft.
GeoPoint snapToTeeArea(GeoPoint p, List<MapFeature> features) {
  for (final f in features) {
    if (f.kind != FeatureKind.tee || f.rings.isEmpty) continue;
    final ring = f.rings.first;
    if (containsPoint(ring, p) || _nearEdge(ring, p)) return centroid(ring);
  }
  return p;
}

/// Gehört eine Abschlagfläche mit Mitte [center] zu [hole]? Ja, wenn sie
/// nahe genug liegt und keine andere Linie näher bei ihr beginnt.
bool _belongsTo(GeoPoint center, CourseHole hole, List<CourseHole> holes) {
  final own = center.distanceTo(hole.tee);
  if (own > teeSearchRadius) return false;
  for (final other in holes) {
    if (other.number == hole.number || !other.hasLine) continue;
    if (center.distanceTo(other.tee) < own) return false;
  }
  return true;
}

/// Liegt [p] höchstens [_gpsSlack] neben dem Rand von [ring]?
/// Für ein paar Meter genügt eine flache Rechnung: ein Grad Breite sind
/// 111 195 m, ein Grad Länge das mal cos(Breite).
bool _nearEdge(List<GeoPoint> ring, GeoPoint p) {
  final k = cos(p.lat * pi / 180);
  (double, double) meters(GeoPoint q) =>
      ((q.lon - p.lon) * 111195 * k, (q.lat - p.lat) * 111195);
  for (var i = 0; i < ring.length; i++) {
    final (ax, ay) = meters(ring[i]);
    final (bx, by) = meters(ring[(i + 1) % ring.length]);
    final dx = bx - ax, dy = by - ay;
    final lengthSq = dx * dx + dy * dy;
    // Lotpunkt von p (hier der Ursprung) auf die Kante, auf sie begrenzt.
    final t = lengthSq == 0
        ? 0.0
        : ((-ax * dx - ay * dy) / lengthSq).clamp(0.0, 1.0);
    final qx = ax + t * dx, qy = ay + t * dy;
    if (qx * qx + qy * qy <= _gpsSlack * _gpsSlack) return true;
  }
  return false;
}
