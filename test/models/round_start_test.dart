import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/course_tee.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/round_start.dart';

void main() {
  CourseLayout layout(String name, int holes) => CourseLayout(
    name: name,
    boundary: const [],
    holes: [
      for (var n = 1; n <= holes; n++)
        CourseHole(
          number: n,
          par: n.isEven ? 4 : 3,
          line: const [GeoPoint(47, 7.5), GeoPoint(47.001, 7.5)], // 111 m
        ),
    ],
  );
  final big = layout('18 Loch', 18);
  final small = layout('9 Loch', 9);
  final course = CourseDetails(
    name: 'Golfpark Moossee',
    layouts: [big, small],
    features: const [],
  );

  Iterable<int> numbers(HoleSelection s, CourseLayout l) => startRound(
    courseName: 'Golfpark Moossee',
    courseKey: 'way/1,way/2',
    course: course,
    layout: l,
    selection: s,
    date: DateTime(2026, 12, 12),
  ).holes.map((h) => h.number);

  test('18 Loch: alle, vordere oder hintere 9', () {
    expect(numbers(HoleSelection.all, big), [for (var n = 1; n <= 18; n++) n]);
    expect(numbers(HoleSelection.front, big), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(numbers(HoleSelection.back, big), [
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
    ]);
  });

  test('9-Loch-Platz: immer Loch 1–9', () {
    expect(numbers(HoleSelection.back, small), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
  });

  test('eigener 6-Loch-Platz: alle 6, egal was gewählt ist', () {
    var six = const CourseLayout.own(name: '6 Loch', holeCount: 6);
    for (var n = 1; n <= 6; n++) {
      six = six.withHole(CourseHole(number: n).withPar(3, lengthMeters: 100));
    }
    expect(six.isComplete, isTrue);
    expect(numbers(HoleSelection.front, six), [1, 2, 3, 4, 5, 6]);
  });

  test('Name, Platz und Werte der Löcher', () {
    final round = startRound(
      courseName: 'Golfpark Moossee',
      courseKey: 'way/1,way/2',
      course: course,
      layout: small,
      date: DateTime(2026, 12, 12),
    );
    expect(round.courseName, 'Golfpark Moossee · 9 Loch');
    expect(round.courseKey, 'way/1,way/2');
    expect(round.layoutName, '9 Loch');
    expect(round.holes.first.par, 3);
    expect(round.holes.first.lengthMeters, 111);
    expect(round.holes.first.strokes, 3); // startet auf Par
  });

  test(
    'Anlage mit nur einem Platz: Name ohne Zusatz, Länge 0 wenn unbekannt',
    () {
      final only = CourseLayout(
        name: 'Golf X',
        boundary: const [],
        holes: [for (var n = 1; n <= 9; n++) CourseHole(number: n, par: 4)],
      );
      final round = startRound(
        courseName: 'Golf X',
        courseKey: 'way/3',
        course: CourseDetails(
          name: 'Golf X',
          layouts: [only],
          features: const [],
        ),
        layout: only,
        date: DateTime(2026, 12, 12),
      );
      expect(round.courseName, 'Golf X');
      expect(round.holes.first.lengthMeters, 0);
    },
  );

  test('mit Abschlag: Name in der Runde, dessen Längen', () {
    final tee = const CourseTee(name: '58').withLength(1, 321);
    final round = startRound(
      courseName: 'Golfpark Moossee',
      courseKey: 'way/1,way/2',
      course: course,
      layout: small,
      tee: tee,
      date: DateTime(2026, 12, 12),
    );
    expect(round.tee, '58');
    expect(round.holes[0].lengthMeters, 321);
    expect(round.holes[1].lengthMeters, 111); // keine eigene Länge
    // Bleibt beim Ändern eines Lochs.
    expect(round.updateHole(0, round.holes[0].addStroke()).tee, '58');
  });
}
