import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/widgets/hole_projection.dart';

void main() {
  const size = Size(300, 400);
  // Ein Loch Richtung Nordosten, mit Knick (Dogleg).
  const tee = GeoPoint(47.0, 7.5);
  const corner = GeoPoint(47.0015, 7.5005);
  const green = GeoPoint(47.0025, 7.503);
  final projection = HoleProjection.fit(
    line: const [tee, corner, green],
    size: size,
  );

  test('Abschlag unten, Grün genau darüber', () {
    final t = projection.toScreen(tee);
    final g = projection.toScreen(green);
    expect(g.dx, closeTo(t.dx, 0.001));
    expect(t.dy, greaterThan(g.dy));
    expect(t.dy, greaterThan(size.height * 0.8));
    expect(g.dy, lessThan(size.height * 0.2));
  });

  test('alles liegt innerhalb der Fläche', () {
    for (final p in const [tee, corner, green]) {
      final o = projection.toScreen(p);
      expect(o.dx, inInclusiveRange(0, size.width));
      expect(o.dy, inInclusiveRange(0, size.height));
    }
  });

  test('Pixel-Abstand passt zur echten Distanz', () {
    final pixels =
        (projection.toScreen(green) - projection.toScreen(tee)).distance;
    expect(
      pixels / projection.pixelsPerMeter,
      closeTo(tee.distanceTo(green), tee.distanceTo(green) * 0.005),
    );
  });

  test('toGeo kehrt toScreen um', () {
    for (final p in const [tee, corner, green, GeoPoint(47.001, 7.499)]) {
      final back = projection.toGeo(projection.toScreen(p));
      expect(back.distanceTo(p), lessThan(0.01)); // unter 1 cm
    }
  });

  test('Rand oben für die Fahne', () {
    final padded = HoleProjection.fit(
      line: const [tee, corner, green],
      size: size,
      topPadding: 28,
    );
    expect(
      padded.toScreen(green).dy,
      greaterThanOrEqualTo(projection.toScreen(green).dy + 28 * 0.9),
    );
    expect(padded.toScreen(tee).dy, lessThanOrEqualTo(size.height));
  });

  test('Mindestausschnitt: kurzer Rest wird nicht riesig', () {
    const near = GeoPoint(47.0024, 7.5029); // ca. 13 m vor dem Grün
    final tight = HoleProjection.fit(line: const [near, green], size: size);
    final wide = HoleProjection.fit(
      line: const [near, green],
      size: size,
      minSpanMeters: 150,
    );
    expect(wide.pixelsPerMeter, closeTo(size.width / 150, 0.001));
    expect(wide.pixelsPerMeter, lessThan(tight.pixelsPerMeter));
  });

  test('zoomed: vergrössert um den Faktor, toGeo bleibt die Umkehrung', () {
    final z = projection.zoomed(2, const Offset(-150, -200));
    expect(z.pixelsPerMeter, projection.pixelsPerMeter * 2);
    final p = projection.toScreen(corner);
    expect(z.toScreen(corner), p * 2 + const Offset(-150, -200));
    expect(z.toGeo(z.toScreen(green)).distanceTo(green), lessThan(0.01));
  });

  test('gleiche Werte = gleiche Projektion (für shouldRepaint)', () {
    final again = HoleProjection.fit(
      line: const [tee, corner, green],
      size: size,
    );
    expect(again, projection);
    expect(projection.zoomed(1, Offset.zero), projection);
    expect(projection.zoomed(1.5, Offset.zero), isNot(projection));
  });

  group('Norden oben (Platz-Editor)', () {
    final north = HoleProjection.northUp(
      area: const [tee, corner, green],
      size: size,
    );

    test('Norden ist oben, Osten rechts', () {
      final t = north.toScreen(tee);
      final g = north.toScreen(green); // nordöstlich vom Abschlag
      expect(g.dy, lessThan(t.dy));
      expect(g.dx, greaterThan(t.dx));
    });

    test('Tippen findet denselben GPS-Punkt wieder', () {
      final back = north.toGeo(north.toScreen(corner));
      expect(back.lat, closeTo(corner.lat, 1e-9));
      expect(back.lon, closeTo(corner.lon, 1e-9));
    });
  });
}
