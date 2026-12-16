import 'dart:math';

/// Ein Punkt auf der Erde in Grad, wie ihn GPS und OpenStreetMap liefern
/// (WGS84). [lat] = Breite (Nord-Süd), [lon] = Länge (Ost-West).
class GeoPoint {
  const GeoPoint(this.lat, this.lon);

  final double lat;
  final double lon;

  /// Mittlerer Erdradius in Metern.
  static const _earthRadius = 6371008.8;

  /// Distanz zu [other] in Metern, mit der Haversine-Formel.
  ///
  /// Die Erde ist rund: Ein Grad Länge ist am Äquator 111 km, in der
  /// Schweiz nur etwa 76 km. Haversine rechnet auf einer Kugel und ist
  /// für Golf-Distanzen auf wenige Zentimeter genau.
  double distanceTo(GeoPoint other) {
    double rad(double deg) => deg * pi / 180;
    final dLat = rad(other.lat - lat);
    final dLon = rad(other.lon - lon);
    final a =
        pow(sin(dLat / 2), 2) +
        cos(rad(lat)) * cos(rad(other.lat)) * pow(sin(dLon / 2), 2);
    return 2 * _earthRadius * asin(sqrt(a));
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => 'GeoPoint($lat, $lon)';
}

/// Länge einer Linie (z. B. Abschlag -> Knick -> Grün) in Metern.
double pathLength(List<GeoPoint> points) {
  var total = 0.0;
  for (var i = 1; i < points.length; i++) {
    total += points[i - 1].distanceTo(points[i]);
  }
  return total;
}

/// Liegt [p] innerhalb des Vielecks [polygon]?
///
/// Strahl-Methode: Von p aus eine Linie nach rechts ziehen und zählen,
/// wie oft sie den Rand kreuzt. Ungerade = innen, gerade = aussen.
bool containsPoint(List<GeoPoint> polygon, GeoPoint p) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i], b = polygon[j];
    if ((a.lat > p.lat) != (b.lat > p.lat) &&
        p.lon < (b.lon - a.lon) * (p.lat - a.lat) / (b.lat - a.lat) + a.lon) {
      inside = !inside;
    }
  }
  return inside;
}

/// Mittelpunkt einer kleinen Fläche (z. B. eines Abschlags): Mittel der
/// Eckpunkte. Für Flächen von ein paar Metern genau genug.
GeoPoint centroid(List<GeoPoint> ring) {
  // Ein geschlossener Ring wiederholt den ersten Punkt am Ende.
  final points = ring.length > 1 && ring.first == ring.last
      ? ring.sublist(0, ring.length - 1)
      : ring;
  var lat = 0.0, lon = 0.0;
  for (final p in points) {
    lat += p.lat;
    lon += p.lon;
  }
  return GeoPoint(lat / points.length, lon / points.length);
}

/// Spiellinie ab [start] statt ab ihrem ersten Punkt, z. B. von einem
/// anderen Abschlag. [start] wird auf die Linie gelotet; von dort geht es
/// zum nächsten Punkt der Linie weiter. Liegt der Abschlag etwas neben der
/// Linie (wie meist), zielt man so auf den Knick bzw. das Grün.
List<GeoPoint> pathFrom(List<GeoPoint> path, GeoPoint start) {
  if (path.length < 2) return [start, ...path];
  // Kleine Distanzen: Breite/Länge als flache Ebene rechnen, die Länge
  // mit cos(Breite) gestaucht (sonst wären Ost-West-Distanzen zu gross).
  final k = cos(start.lat * pi / 180);
  (double, double) flat(GeoPoint p) => (p.lon * k, p.lat);
  final (px, py) = flat(start);
  var best = 0;
  var bestDistance = double.infinity;
  for (var i = 0; i < path.length - 1; i++) {
    final (ax, ay) = flat(path[i]);
    final (bx, by) = flat(path[i + 1]);
    final dx = bx - ax, dy = by - ay;
    final lengthSq = dx * dx + dy * dy;
    // t: wo auf dem Abschnitt der Lotpunkt liegt (0 = Anfang, 1 = Ende).
    final t = lengthSq == 0
        ? 0.0
        : (((px - ax) * dx + (py - ay) * dy) / lengthSq).clamp(0.0, 1.0);
    final qx = ax + t * dx - px, qy = ay + t * dy - py;
    final distance = qx * qx + qy * qy;
    if (distance < bestDistance) {
      bestDistance = distance;
      best = i;
    }
  }
  return [start, ...path.sublist(best + 1)];
}
