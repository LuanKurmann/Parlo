import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/green.dart';

void main() {
  test('vorne, Mitte, hinten bei einem runden Grün', () {
    // Grün als Quadrat, ca. 22 m breit, Mitte bei 47.0001 / 7.5.
    const green = Green(
      center: GeoPoint(47.0001, 7.5),
      outline: [
        GeoPoint(47.0000, 7.49985),
        GeoPoint(47.0000, 7.50015),
        GeoPoint(47.0002, 7.50015),
        GeoPoint(47.0002, 7.49985),
      ],
    );
    // 0.001 Grad (≈ 111 m) südlich der Mitte.
    final d = green.distancesFrom(const GeoPoint(46.9991, 7.5));
    expect(d.center, 111);
    expect(d.front, 101); // vordere Ecken
    expect(d.back, 123); // hintere Ecken
  });

  test('ohne Umriss nur die Mitte', () {
    const green = Green(center: GeoPoint(47.001, 7.5));
    final d = green.distancesFrom(const GeoPoint(47, 7.5));
    expect(d.front, isNull);
    expect(d.center, 111);
    expect(d.back, isNull);
  });

  test('Moossee: jedes Loch findet sein Grün', () {
    final course = parseCourse(
      jsonDecode(File('test/fixtures/moossee_overpass.json').readAsStringSync())
          as Map<String, dynamic>,
      name: 'Golfpark Moossee',
      osmIds: const ['way/164019638', 'way/335066640'],
    );
    final layout = course.layouts.first;
    final greens = greensFor(course, layout);

    expect(greens.keys, hasLength(18));
    final withOutline = greens.values.where((g) => g.outline.isNotEmpty);
    expect(withOutline.length, greaterThanOrEqualTo(16));

    // Vom Abschlag aus: Länge des Lochs ≈ Distanz zur Mitte (gerade Löcher).
    final hole17 = layout.hole(17)!; // Par 3
    final d = greens[17]!.distancesFrom(hole17.tee);
    expect(d.center, closeTo(hole17.lengthMeters!, 2));
    expect(d.front!, lessThan(d.center));
    expect(d.back!, greaterThan(d.center));
  });
}
