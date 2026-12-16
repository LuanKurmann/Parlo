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
    // Linie 334 m nach Norden. 0.0001° Breite sind etwa 11 m.
    const hole = CourseHole(
      number: 1,
      par: 4,
      line: [GeoPoint(47, 7.5), GeoPoint(47.003, 7.5)],
    );
    final t0 = DateTime(2026, 12, 16, 10);
    DateTime at(int seconds) => t0.add(Duration(seconds: seconds));
    TeeWatch watch([CourseHole h = hole]) =>
        TeeWatch(hole: h, holes: [h], features: const []);

    test('ohne Flächen entscheidet teeSpot nichts', () {
      const p = GeoPoint(47.0001, 7.5001);
      expect(teeSpot(p, hole, const [hole], const []), isNull);
    });

    test('vorderer Abschlag: Stelle, an der man 15 s stand', () {
      const front = GeoPoint(47.00054, 7.5); // 60 m vor dem Linienanfang
      final w = watch()..add(front, at(0));
      expect(w.spot(at(10)), isNull); // erst 10 s
      expect(w.spot(at(16)), front);
    });

    test('GPS meldet sich erst beim Weggehen: zählt trotzdem', () {
      const front = GeoPoint(47.00054, 7.5);
      final w = watch()
        ..add(front, at(0))
        ..add(const GeoPoint(47.00080, 7.5), at(30)); // 29 m weiter
      expect(w.spot(at(31)), front);
    });

    test('GPS zittert beim Stehen: bleibt dieselbe Stelle', () {
      const front = GeoPoint(47.00054, 7.5);
      final w = watch()
        ..add(front, at(0))
        ..add(const GeoPoint(47.00060, 7.50005), at(8)) // ca. 8 m daneben
        ..add(const GeoPoint(47.00050, 7.49995), at(16));
      expect(w.spot(at(16)), front);
    });

    test('nur durchgehen: kein Abschlag', () {
      final w = watch();
      for (var i = 0; i < 15; i++) {
        // Alle 5 s 11 m weiter, die Linie entlang.
        w.add(GeoPoint(47 + i * 0.0001, 7.5), at(i * 5));
      }
      expect(w.spot(at(75)), isNull);
    });

    test('die erste Stelle zählt, nicht die beim Ball', () {
      const tee = GeoPoint(47.0001, 7.5);
      const ball = GeoPoint(47.0012, 7.5); // 133 m weiter, noch nahe
      final w = watch()
        ..add(tee, at(0))
        ..add(ball, at(60))
        ..add(const GeoPoint(47.0013, 7.5), at(90));
      expect(w.spot(at(90)), tee);
    });

    test('neben der Linie: kein Abschlag', () {
      const side = GeoPoint(47.0005, 7.5004); // ca. 30 m östlich
      final w = watch()..add(side, at(0));
      expect(w.spot(at(60)), isNull);
    });

    test('in der zweiten Hälfte des Lochs: kein Abschlag', () {
      // Par 3, 150 m. 100 m vom Linienanfang ist näher am Grün.
      const short = CourseHole(
        number: 1,
        par: 3,
        line: [GeoPoint(47, 7.5), GeoPoint(47.00135, 7.5)],
      );
      final w = watch(short)..add(const GeoPoint(47.0009, 7.5), at(0));
      expect(w.spot(at(60)), isNull);
    });
  });

  test('mit Flächen: Mitte der Fläche, sofort', () {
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
    const hole = CourseHole(
      number: 1,
      par: 4,
      line: [GeoPoint(47.00005, 7.5001), GeoPoint(47.003, 7.5)],
    );
    final now = DateTime(2026, 12, 16, 10);
    final w = TeeWatch(hole: hole, holes: const [hole], features: [area])
      ..add(const GeoPoint(47.00002, 7.50003), now);
    final spot = w.spot(now)!;
    expect(spot.distanceTo(const GeoPoint(47.00005, 7.5001)), lessThan(0.5));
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
