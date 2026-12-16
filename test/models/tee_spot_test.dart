import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/tee_spot.dart';

void main() {
  group('Moossee (echte OSM-Daten)', () {
    late CourseDetails course;
    late CourseLayout layout;

    setUpAll(() {
      final json = jsonDecode(
        File('test/fixtures/moossee_overpass.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      course = parseCourse(
        json,
        name: 'Golfpark Moossee',
        osmIds: const ['way/164019638', 'way/335066640'],
      );
      layout = course.layouts.first;
    });

    GeoPoint? spot(int hole, GeoPoint at) =>
        teeSpot(at, layout.hole(hole)!, layout.holes, course.features);

    test('auf dem vorderen Abschlag von Loch 1: Mitte der Fläche', () {
      // Fläche 22 m vor dem Linienanfang, Mitte 47.027829 / 7.464548.
      final result = spot(1, const GeoPoint(47.02783, 7.46455))!;
      expect(
        result.distanceTo(const GeoPoint(47.027829, 7.464548)),
        lessThan(1),
      );
    });

    test('knapp neben der Fläche (GPS ungenau) zählt noch', () {
      // Etwa 5 m nördlich der Mitte des hintersten Abschlags.
      final result = spot(1, const GeoPoint(47.027940, 7.464266));
      expect(result, isNotNull);
    });

    test('Abschlag von Loch 2 zählt nicht für Loch 1', () {
      const tee2 = GeoPoint(47.024983, 7.467646);
      expect(spot(1, tee2), isNull);
      expect(spot(2, tee2), isNotNull);
    });

    test('auf dem Fairway, nicht auf einem Abschlag: nichts', () {
      // Zwischen Abschlag und Grün von Loch 1.
      expect(spot(1, const GeoPoint(47.0270, 7.4657)), isNull);
    });
  });

  group('Loch ohne Abschlagflächen in OSM', () {
    const hole = CourseHole(
      number: 1,
      par: 4,
      line: [GeoPoint(47, 7.5), GeoPoint(47.003, 7.5)],
    );

    test('nahe am Linienanfang: die Position selbst', () {
      const at = GeoPoint(47.0001, 7.5001); // ca. 14 m
      expect(teeSpot(at, hole, const [hole], const []), at);
    });

    test('weiter weg: nichts', () {
      const at = GeoPoint(47.0005, 7.5); // ca. 56 m
      expect(teeSpot(at, hole, const [hole], const []), isNull);
    });
  });

  test('von Hand setzen: rastet auf der Abschlagfläche ein', () {
    const area = MapFeature(
      kind: FeatureKind.tee,
      rings: [
        [
          GeoPoint(47, 7.5),
          GeoPoint(47, 7.5002),
          GeoPoint(47.0001, 7.5002),
          GeoPoint(47.0001, 7.5),
        ],
      ],
    );
    final inside = snapToTeeArea(const GeoPoint(47.00002, 7.50003), [area]);
    expect(inside.lat, closeTo(47.00005, 1e-9));
    expect(inside.lon, closeTo(7.5001, 1e-9));
    // Etwa 4 m südlich der Fläche: rastet noch ein.
    final beside = snapToTeeArea(const GeoPoint(46.99997, 7.5001), [area]);
    expect(beside.lat, closeTo(47.00005, 1e-9));
    // Weit weg: bleibt, wo man getippt hat.
    const far = GeoPoint(47.001, 7.5);
    expect(snapToTeeArea(far, [area]), far);
  });
}
