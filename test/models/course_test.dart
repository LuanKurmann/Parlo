import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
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
}
