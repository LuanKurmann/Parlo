import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/fairway_check.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/penalty.dart';

void main() {
  // Loch nach Norden, ca. 330 m. 0.0001° Breite ≈ 11 m,
  // 0.0001° Länge ≈ 7.6 m auf 47°.
  const hole = CourseHole(
    number: 1,
    par: 4,
    line: [GeoPoint(47.0, 7.5), GeoPoint(47.003, 7.5)],
  );
  // Fairway 150–280 m vom Abschlag, ca. 30 m breit.
  const fairway = MapFeature(
    kind: FeatureKind.fairway,
    rings: [
      [
        GeoPoint(47.00135, 7.4998),
        GeoPoint(47.00135, 7.5002),
        GeoPoint(47.0025, 7.5002),
        GeoPoint(47.0025, 7.4998),
      ],
      // Bunker mitten im Fairway.
      [
        GeoPoint(47.0020, 7.49995),
        GeoPoint(47.0020, 7.50005),
        GeoPoint(47.0021, 7.50005),
        GeoPoint(47.0021, 7.49995),
      ],
    ],
  );

  test('auf dem Fairway', () {
    expect(
      fairwayFor(hole, const GeoPoint(47.0019, 7.5001), [fairway]),
      Fairway.hit,
    );
  });

  test('links und rechts vom Fairway', () {
    expect(
      fairwayFor(hole, const GeoPoint(47.0019, 7.4994), [fairway]),
      Fairway.left,
    );
    expect(
      fairwayFor(hole, const GeoPoint(47.0019, 7.5006), [fairway]),
      Fairway.right,
    );
  });

  test('Bunker im Fairway zählt nicht als getroffen', () {
    // Leicht östlich der Linie = rechts.
    expect(
      fairwayFor(hole, const GeoPoint(47.00205, 7.50002), [fairway]),
      Fairway.right,
    );
  });

  test('Loch nach Süden: links und rechts drehen sich', () {
    const south = CourseHole(
      number: 2,
      par: 4,
      line: [GeoPoint(47.003, 7.5), GeoPoint(47.0, 7.5)],
    );
    expect(
      fairwayFor(south, const GeoPoint(47.0019, 7.4994), [fairway]),
      Fairway.right,
    );
  });

  test('langes Fairway: nah an der Kante zählt, auch weit weg von Ecken', () {
    const long = MapFeature(
      kind: FeatureKind.fairway,
      rings: [
        [
          GeoPoint(47.0005, 7.4998),
          GeoPoint(47.0005, 7.5002),
          GeoPoint(47.0030, 7.5002),
          GeoPoint(47.0030, 7.4998),
        ],
      ],
    );
    // ≈ 91 m neben der Kante, aber ≈ 166 m von der nächsten Ecke.
    expect(
      fairwayFor(hole, const GeoPoint(47.00175, 7.5014), [long]),
      Fairway.right,
    );
  });

  test('ohne Fairway in der Nähe: unbekannt', () {
    expect(fairwayFor(hole, const GeoPoint(47.0019, 7.5006), const []), isNull);
    // Fairway über 120 m weg.
    expect(
      fairwayFor(hole, const GeoPoint(47.0019, 7.5030), [fairway]),
      isNull,
    );
  });
}
