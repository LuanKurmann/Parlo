import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/club_distances.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/shot.dart';

void main() {
  const start = GeoPoint(47, 7.5);

  /// Schlag nach Norden mit ungefähr [meters] Länge.
  Shot shot(Club club, int meters) =>
      Shot(from: start, to: GeoPoint(47 + meters / 111195, 7.5), club: club);

  Round roundWith(List<Shot> shots) {
    var r = DemoCourse.newRound(date: DateTime(2026, 12, 12));
    for (final (i, s) in shots.indexed) {
      r = r.updateHole(i, r.holes[i].addShot(s));
    }
    return r;
  }

  test('Median ab 3 Schlägen, sonst Standard', () {
    final rounds = [
      roundWith([
        shot(Club.iron7, 140),
        shot(Club.iron7, 20), // getoppt
        shot(Club.iron7, 145),
        shot(Club.driver, 230),
      ]),
    ];
    final d = clubDistances(rounds, const [
      Club.driver,
      Club.iron7,
      Club.pitchingWedge,
    ]);
    final byClub = {for (final x in d) x.club: x};

    expect(byClub[Club.iron7]!.measured, isTrue);
    expect(byClub[Club.iron7]!.meters, 140); // Median, nicht Ø 102
    expect(byClub[Club.iron7]!.shots, 3);
    expect(byClub[Club.driver]!.measured, isFalse);
    expect(byClub[Club.driver]!.meters, 210); // Standard
    expect(byClub[Club.driver]!.shots, 1);
    expect(byClub[Club.pitchingWedge]!.shots, 0);
    // Sortiert von lang nach kurz.
    expect(d.map((x) => x.club), [Club.driver, Club.iron7, Club.pitchingWedge]);
  });

  test('Schläge in die Strafe zählen nicht', () {
    // Ins Aus, "Alte Stelle": Ziel = Start, also 0 m. Ins Wasser, gedroppt
    // irgendwo: die Distanz sagt nichts über den Schläger.
    final rounds = [
      roundWith([
        shot(Club.driver, 230),
        shot(Club.driver, 240),
        shot(Club.driver, 250),
        const Shot(
          from: start,
          to: start,
          club: Club.driver,
          drop: PenaltyType.outOfBounds,
          back: true,
        ),
        Shot(
          from: start,
          to: const GeoPoint(47.0005, 7.5),
          club: Club.driver,
          drop: PenaltyType.water,
        ),
      ]),
    ];
    final driver = clubDistances(rounds, const []).single;
    expect(driver.shots, 3);
    expect(driver.meters, 240);
  });

  test('Median bei gerader Anzahl', () {
    final rounds = [
      roundWith([
        for (final m in [100, 110, 120, 130]) shot(Club.iron9, m),
      ]),
    ];
    expect(clubDistances(rounds, const []).single.meters, 115);
  });

  test('Vorschlag: kürzester Schläger, der reicht', () {
    final d = clubDistances(const [], Club.standard);
    expect(suggestClub(140, d, Club.standard), Club.iron6); // 145 m
    expect(suggestClub(135, d, Club.standard), Club.iron7);
    expect(suggestClub(260, d, Club.standard), Club.driver); // keiner reicht
    expect(suggestClub(30, d, Club.standard), Club.lobWedge);
    expect(suggestClub(15, d, Club.standard), isNull); // Chip/Putt
    // Nur was im Bag ist:
    expect(
      suggestClub(140, d, const [Club.driver, Club.iron5, Club.iron8]),
      Club.iron5,
    );
  });
}
