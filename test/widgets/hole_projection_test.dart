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
}
