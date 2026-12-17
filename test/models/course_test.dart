import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/course_tee.dart';
import 'package:parlo/models/geo_point.dart';

void main() {
  group('Neu laden behält eigene Ergänzungen', () {
    const line = [GeoPoint(47, 7.5), GeoPoint(47.003, 7.5)];

    CourseDetails course(List<CourseHole> holes, {String layout = '18 Loch'}) =>
        CourseDetails(
          name: 'Testplatz',
          layouts: [CourseLayout(name: layout, holes: holes, boundary: [])],
          features: const [],
        );

    test('OSM-Par gilt, fehlendes Par kommt vom eigenen Eintrag', () {
      final old = course(const [
        CourseHole(number: 1, line: line, par: 4),
        CourseHole(number: 2, line: line, par: 5), // von Hand
      ]);
      final fresh = course(const [
        CourseHole(number: 1, line: line, par: 3), // in OSM korrigiert
        CourseHole(number: 2, line: line),
      ]);

      final holes = fresh.keepingEditsFrom(old).layouts.single.holes;
      expect(holes.map((h) => h.par), [3, 5]);
      expect(holes[1].hasLine, isTrue);
    });

    test('ergänztes Loch und eigene Länge bleiben', () {
      final old = course(const [
        CourseHole(number: 1, line: line, par: 4, manualLengthMeters: 360),
        CourseHole(number: 2, par: 3, manualLengthMeters: 150), // fehlte
      ]);
      final fresh = course(const [CourseHole(number: 1, line: line, par: 4)]);

      final holes = fresh.keepingEditsFrom(old).layouts.single.holes;
      expect(holes.map((h) => (h.number, h.par, h.lengthMeters)), [
        (1, 4, 360),
        (2, 3, 150),
      ]);
    });

    test('neue Daten aus OSM kommen dazu, andere Plätze bleiben unberührt', () {
      final old = course(const [CourseHole(number: 1, par: 4)]);
      final fresh = CourseDetails(
        name: 'Testplatz',
        layouts: const [
          CourseLayout(
            name: '18 Loch',
            holes: [CourseHole(number: 1, line: line, par: 4)],
            boundary: [],
          ),
          CourseLayout(
            name: '9 Loch',
            holes: [CourseHole(number: 1, line: line)],
            boundary: [],
          ),
        ],
        features: const [],
      );

      final merged = fresh.keepingEditsFrom(old);
      expect(merged.layouts.first.holes.single.hasLine, isTrue);
      // Der 9-Loch-Platz war vorher nicht da: unverändert, ohne Par.
      expect(merged.layouts.last.holes.single.par, isNull);
    });
  });

  group('Neu laden: Plätze finden sich auch mit neuem Namen', () {
    // Zwei Plätze, deutlich auseinander (ca. 1 km).
    const lineA = [GeoPoint(47, 7.5), GeoPoint(47.003, 7.5)];
    const lineB = [GeoPoint(47.01, 7.5), GeoPoint(47.013, 7.5)];
    List<CourseHole> holes(List<GeoPoint> line) => [
      for (var n = 1; n <= 9; n++) CourseHole(number: n, line: line, par: 4),
    ];
    final yellow = const CourseTee(name: 'Gelb').withLength(1, 300);

    test('OSM nennt den Platz neu "18 Loch": Abschläge bleiben', () {
      // Bisher der einzige Platz, benannt wie die Anlage.
      final old = CourseDetails(
        name: 'Golfpark X',
        layouts: [
          CourseLayout(
            name: 'Golfpark X',
            holes: holes(lineA),
            boundary: const [],
          ).withTees([yellow]),
        ],
        features: const [],
      );
      // Jetzt mit einem neuen Kurzplatz daneben: Namen nach Lochzahl.
      final fresh = CourseDetails(
        name: 'Golfpark X',
        layouts: [
          CourseLayout(
            name: '18 Loch',
            holes: holes(lineA),
            boundary: const [],
          ),
          CourseLayout(name: '9 Loch', holes: holes(lineB), boundary: const []),
        ],
        features: const [],
      );

      final merged = fresh.keepingEditsFrom(old);
      // Der alte Name bleibt: Runden finden ihren Platz so wieder.
      expect(merged.layouts.map((l) => l.name), ['Golfpark X', '9 Loch']);
      expect(merged.layouts.first.tee('Gelb')!.lengths[1], 300);
      expect(merged.layouts.last.tees, isEmpty);
    });

    test('Platz fehlt in OSM: er bleibt, wie er war', () {
      final old = CourseDetails(
        name: 'Golfpark X',
        layouts: [
          CourseLayout(
            name: '18 Loch',
            holes: holes(lineA),
            boundary: const [],
          ),
          CourseLayout(
            name: '9 Loch',
            holes: holes(lineB),
            boundary: const [],
          ).withTees([yellow]),
        ],
        features: const [],
      );
      final fresh = CourseDetails(
        name: 'Golfpark X',
        layouts: [
          CourseLayout(
            name: 'Golfpark X',
            holes: holes(lineA),
            boundary: const [],
          ),
        ],
        features: const [],
      );

      final merged = fresh.keepingEditsFrom(old);
      expect(merged.layouts.map((l) => l.name), ['18 Loch', '9 Loch']);
      expect(merged.layouts.last.tee('Gelb'), isNotNull);
    });

    test('eigener Platz und neuer OSM-Platz mit gleichem Namen', () {
      final old = const CourseDetails(
        name: 'Golfpark X',
        layouts: [],
        features: [],
      ).withAddedLayout(const CourseLayout.own(name: '9 Loch', holeCount: 9));
      final fresh = CourseDetails(
        name: 'Golfpark X',
        layouts: [
          CourseLayout(name: '9 Loch', holes: holes(lineB), boundary: const []),
        ],
        features: const [],
      );

      final merged = fresh.keepingEditsFrom(old);
      expect(merged.layouts.map((l) => (l.name, l.own)), [
        ('9 Loch (OSM)', false),
        ('9 Loch', true),
      ]);
    });
  });

  group('Eigener Platz', () {
    test('6 Löcher, alle zu ergänzen, JSON hin und zurück', () {
      const six = CourseLayout.own(name: '6 Loch', holeCount: 6);
      expect(six.expectedHoles, 6);
      expect(six.holesToComplete, [1, 2, 3, 4, 5, 6]);

      final done = six.withHole(const CourseHole(number: 1, par: 3));
      final copy = CourseLayout.fromJson(done.toJson());
      expect((copy.own, copy.holeCount, copy.expectedHoles), (true, 6, 6));
      expect(copy.holesToComplete, [2, 3, 4, 5, 6]);
    });

    test('OSM-Kurzplatz mit 6 Löchern, lückenhafter Platz bleibt 9', () {
      CourseLayout withHoles(List<int> numbers) => CourseLayout(
        name: 'Platz',
        holes: [for (final n in numbers) CourseHole(number: n, par: 3)],
        boundary: const [],
      );
      expect(withHoles([1, 2, 3, 4, 5, 6]).expectedHoles, 6);
      expect(withHoles([1, 2, 5, 6]).expectedHoles, 9);
      expect(withHoles([1, 2, 3, 4, 5, 6, 7]).expectedHoles, 9);
    });

    test('alte gespeicherte Plätze ohne die neuen Felder', () {
      final json = const CourseLayout(
        name: '9 Loch',
        holes: [CourseHole(number: 9, par: 4)],
        boundary: [],
      ).toJson();
      expect(json.containsKey('own'), isFalse);
      final copy = CourseLayout.fromJson(json);
      expect((copy.own, copy.holeCount, copy.expectedHoles), (false, null, 9));
    });

    test('bleibt beim Neu-Laden, OSM-Plätze werden aktualisiert', () {
      const osm = CourseLayout(
        name: '18 Loch',
        holes: [CourseHole(number: 1, par: 4)],
        boundary: [],
      );
      final old = const CourseDetails(
        name: 'Testplatz',
        layouts: [osm],
        features: [],
      ).withAddedLayout(const CourseLayout.own(name: '6 Loch', holeCount: 6));
      const fresh = CourseDetails(
        name: 'Testplatz',
        layouts: [osm],
        features: [],
      );

      final merged = fresh.keepingEditsFrom(old);
      expect(merged.layouts.map((l) => l.name), ['18 Loch', '6 Loch']);
      expect(merged.withoutLayout(1).layouts.map((l) => l.name), ['18 Loch']);
    });
  });
}
