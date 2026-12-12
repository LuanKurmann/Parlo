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
