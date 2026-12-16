import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/geo_point.dart';

void main() {
  test('Distanz Bern – Zürich (Luftlinie ca. 95 km)', () {
    const bern = GeoPoint(46.9481, 7.4474);
    const zuerich = GeoPoint(47.3769, 8.5417);
    expect(bern.distanceTo(zuerich) / 1000, closeTo(95.5, 1));
  });

  test('kurze Distanz: 0.001 Grad Breite sind ca. 111 m', () {
    const a = GeoPoint(47, 7.5);
    const b = GeoPoint(47.001, 7.5);
    expect(a.distanceTo(b), closeTo(111.2, 0.2));
    expect(a.distanceTo(a), 0);
  });

  test('Länge einer Linie mit Knick', () {
    const tee = GeoPoint(47, 7.5);
    const knick = GeoPoint(47.001, 7.5);
    const green = GeoPoint(47.002, 7.5);
    expect(
      pathLength([tee, knick, green]),
      closeTo(tee.distanceTo(green), 0.01),
    );
    expect(pathLength([tee]), 0);
  });

  test('Punkt im Vieleck', () {
    const square = [
      GeoPoint(47, 7),
      GeoPoint(47, 8),
      GeoPoint(48, 8),
      GeoPoint(48, 7),
    ];
    expect(containsPoint(square, const GeoPoint(47.5, 7.5)), isTrue);
    expect(containsPoint(square, const GeoPoint(46.5, 7.5)), isFalse);
    expect(containsPoint(square, const GeoPoint(47.5, 8.5)), isFalse);
  });

  test('Mittelpunkt einer Fläche, offen oder geschlossen', () {
    const ring = [
      GeoPoint(47, 7.5),
      GeoPoint(47, 7.502),
      GeoPoint(47.002, 7.502),
      GeoPoint(47.002, 7.5),
    ];
    // Kommazahlen sind nie ganz genau: auf 1e-9 Grad (< 1 mm) vergleichen.
    for (final c in [
      centroid(ring),
      centroid([...ring, ring.first]),
    ]) {
      expect(c.lat, closeTo(47.001, 1e-9));
      expect(c.lon, closeTo(7.501, 1e-9));
    }
  });

  group('Spiellinie ab anderem Abschlag', () {
    const a = GeoPoint(47, 7.5), b = GeoPoint(47.002, 7.5);
    const c = GeoPoint(47.004, 7.5);

    test('neben dem ersten Abschnitt: zum Knick weiter', () {
      const start = GeoPoint(47.0005, 7.5001);
      expect(pathFrom([a, b, c], start), [start, b, c]);
    });

    test('hinter dem Anfang (weiter hinten): auch zum Knick', () {
      const start = GeoPoint(46.999, 7.5);
      expect(pathFrom([a, b, c], start), [start, b, c]);
    });

    test('nach dem Knick: direkt zum Grün', () {
      const start = GeoPoint(47.003, 7.5002);
      expect(pathFrom([a, b, c], start), [start, c]);
    });
  });
}
