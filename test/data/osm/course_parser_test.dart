import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/geo_point.dart';

void main() {
  group('Golfpark Moossee (echte OSM-Daten)', () {
    late CourseDetails course;

    setUpAll(() {
      // Gespeicherte Antwort statt Internet: Der Test ist schnell und
      // liefert immer dasselbe Ergebnis.
      final json = jsonDecode(
        File('test/fixtures/moossee_overpass.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      course = parseCourse(
        json,
        name: 'Golfpark Moossee',
        osmIds: const ['way/164019638', 'way/335066640'],
      );
    });

    test('zwei Plätze: 18 Loch und 9 Loch', () {
      expect(course.layouts.map((l) => l.name), ['18 Loch', '9 Loch']);
      expect(course.layouts.first.expectedHoles, 18);
      expect(course.layouts.last.expectedHoles, 9);
    });

    test('Löcher mit Par und Länge', () {
      final big = course.layouts.first;
      final hole18 = big.holes.firstWhere((h) => h.number == 18);
      expect(hole18.par, 4);
      expect(hole18.lengthMeters, inInclusiveRange(370, 410));
      // Sortiert und ohne doppelte Nummern.
      final numbers = big.holes.map((h) => h.number).toList();
      expect(numbers, [...numbers]..sort());
      expect(numbers.toSet(), hasLength(numbers.length));
      expect(big.missingHoles, isNot(contains(18)));
    });

    test('alles Mögliche für die Karte', () {
      int count(FeatureKind k) =>
          course.features.where((f) => f.kind == k).length;
      expect(count(FeatureKind.tree), greaterThan(100));
      expect(count(FeatureKind.stream), greaterThan(10));
      expect(count(FeatureKind.building), greaterThan(50));
      expect(count(FeatureKind.woods), greaterThan(5));
      expect(count(FeatureKind.green), greaterThan(20));
      expect(count(FeatureKind.pin), greaterThan(20));
      expect(count(FeatureKind.path), greaterThan(10));
    });

    test('Zeichen-Reihenfolge: Wald zuerst, Bäume zuletzt', () {
      final kinds = course.features.map((f) => f.kind.index).toList();
      expect(kinds, [...kinds]..sort());
    });
  });

  group('joinSegments', () {
    const a = GeoPoint(0, 0), b = GeoPoint(0, 1), c = GeoPoint(1, 1);

    test('hängt Stücke aneinander, auch umgedrehte', () {
      // a->b, dann c->b (falsch herum), dann c->a
      final rings = joinSegments([
        [a, b],
        [c, b],
        [c, a],
      ]);
      expect(rings, hasLength(1));
      expect(rings.single.first, rings.single.last); // geschlossen
      expect(rings.single, hasLength(4));
    });

    test('getrennte Stücke bleiben getrennt', () {
      const d = GeoPoint(5, 5), e = GeoPoint(6, 6);
      expect(
        joinSegments([
          [a, b],
          [d, e],
        ]),
        hasLength(2),
      );
    });
  });
}
