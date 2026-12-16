import 'dart:math';

import 'course.dart';
import 'geo_point.dart';

/// Weiter als das vom Anfang der Spiellinie liegt kein Abschlag dieses
/// Lochs. Die Abschläge eines Lochs liegen meist innerhalb von 100 m.
const teeSearchRadius = 150.0;

/// Ohne Abschlagflächen in OSM: so weit neben der Spiellinie kann noch
/// ein Abschlag liegen.
const _nearLine = 20.0;

/// Ohne Abschlagflächen in OSM zählt eine Stelle erst als Abschlag, wenn
/// man so lange dort stand. Am Abschlag wartet man immer kurz; wer nur
/// über das Fairway zum Ball geht, bleibt nicht stehen.
const teeDwell = Duration(seconds: 15);

/// So weit wandert die GPS-Position, auch wenn man still steht.
const _dwellRadius = 12.0;

/// GPS ist auf ein paar Meter ungenau: so nahe an einer Abschlagfläche
/// zählt noch als darauf.
const _gpsSlack = 8.0;

/// Steht man bei [position] auf einem Abschlag von Loch [hole]? Dann die
/// Stelle des Abschlags, sonst null.
///
/// - Hat das Loch Abschlagflächen in OSM: Mitte der Fläche, auf (oder
///   knapp neben) der man steht. Die Mitte statt der GPS-Position, damit
///   ein GPS-Zittern die gemerkte Lage nicht verschiebt.
/// - Sonst null: Ohne Flächen entscheidet [TeeWatch], wo man stand.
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
  for (final ring in teeAreas(hole, holes, features)) {
    if (containsPoint(ring, position) || _nearEdge(ring, position)) {
      return centroid(ring);
    }
  }
  return null;
}

/// Abschlagflächen aus OSM, die zu [hole] gehören.
List<List<GeoPoint>> teeAreas(
  CourseHole hole,
  List<CourseHole> holes,
  List<MapFeature> features,
) => [
  for (final f in features)
    if (f.kind == FeatureKind.tee && f.rings.isNotEmpty)
      if (_belongsTo(centroid(f.rings.first), hole, holes)) f.rings.first,
];

/// Ohne Abschlagflächen: Kann bei [position] ein Abschlag von [hole]
/// liegen? Ja, wenn sie höchstens [teeSearchRadius] vom Anfang der
/// Spiellinie und höchstens [_nearLine] neben ihr liegt, und noch in der
/// ersten Hälfte des Lochs (vordere Abschläge sind selten so weit vorne).
bool nearTeeLine(GeoPoint position, CourseHole hole) {
  if (!hole.hasLine) return false;
  if (position.distanceTo(hole.tee) > teeSearchRadius) return false;
  if (position.distanceTo(hole.green) < pathLength(hole.line) / 2) {
    return false;
  }
  return _distanceToPath(hole.line, position) <= _nearLine;
}

/// Merkt sich vor dem ersten Schlag eines Lochs, auf welchem Abschlag man
/// steht. Bekommt jede GPS-Position mit ihrer Zeit.
///
/// - Mit Abschlagflächen in OSM: die Mitte der letzten Fläche, auf der man
///   stand (siehe [teeSpot]).
/// - Ohne: die erste Stelle nahe der Spiellinie ([nearTeeLine]), an der
///   man mindestens [teeDwell] stand. Die erste, damit später nicht die
///   Stelle beim Ball zählt, wo man ja auch kurz steht.
///
/// GPS meldet sich oft nur, wenn man sich bewegt. Wie lange man stand,
/// zeigt sich deshalb erst beim Weggehen oder mit [spot] und der Uhrzeit.
class TeeWatch {
  TeeWatch({required this.hole, required this.holes, required this.features})
    : _hasAreas = teeAreas(hole, holes, features).isNotEmpty;

  final CourseHole hole;
  final List<CourseHole> holes;
  final List<MapFeature> features;
  final bool _hasAreas;

  GeoPoint? _onArea;
  GeoPoint? _stood;
  GeoPoint? _here;
  DateTime? _since;

  /// Neue Position [p], gemessen um [at].
  void add(GeoPoint p, DateTime at) {
    if (_hasAreas) {
      _onArea = teeSpot(p, hole, holes, features) ?? _onArea;
      return;
    }
    if (_stood != null) return;
    final here = _here;
    // Noch an derselben Stelle: Die Zeit läuft weiter.
    if (here != null && p.distanceTo(here) <= _dwellRadius) return;
    _settle(at);
    if (_stood != null) return;
    final candidate = nearTeeLine(p, hole);
    _here = candidate ? p : null;
    _since = candidate ? at : null;
  }

  /// Der Abschlag, auf dem man (bis [now]) stand, sonst null.
  GeoPoint? spot(DateTime now) {
    if (_hasAreas) return _onArea;
    _settle(now);
    return _stood;
  }

  /// Stand man bis [now] lange genug an der aktuellen Stelle?
  void _settle(DateTime now) {
    final here = _here, since = _since;
    if (_stood != null || here == null || since == null) return;
    if (now.difference(since) >= teeDwell) _stood = here;
  }
}

/// Kürzeste Distanz in Metern von [p] zum Linienzug [path], flach
/// gerechnet wie bei [_nearEdge].
double _distanceToPath(List<GeoPoint> path, GeoPoint p) {
  final k = cos(p.lat * pi / 180);
  (double, double) meters(GeoPoint q) =>
      ((q.lon - p.lon) * 111195 * k, (q.lat - p.lat) * 111195);
  var best = double.infinity;
  for (var i = 0; i < path.length - 1; i++) {
    final (ax, ay) = meters(path[i]);
    final (bx, by) = meters(path[i + 1]);
    final dx = bx - ax, dy = by - ay;
    final lengthSq = dx * dx + dy * dy;
    final t = lengthSq == 0
        ? 0.0
        : ((-ax * dx - ay * dy) / lengthSq).clamp(0.0, 1.0);
    final qx = ax + t * dx, qy = ay + t * dy;
    best = min(best, sqrt(qx * qx + qy * qy));
  }
  return best;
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
