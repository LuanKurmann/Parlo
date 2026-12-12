import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/round_stats.dart';

void main() {
  test('ohne Runden: keine Werte', () {
    final stats = RoundStats.from([]);

    expect(stats.fairwayPercent, isNull);
    expect(stats.puttsPerHole, isNull);
    expect(stats.penaltiesPerRound, isNull);
    expect(stats.trend, isEmpty);
  });

  test('rechnet Durchschnitte über alle Runden', () {
    // Runde 1: 9 Loch, 7 Fairway-Löcher, alle getroffen, 18 Putts, 0 Strafen.
    final a = DemoCourse.newRound(date: DateTime(2026, 12, 1));
    // Runde 2: Fairway auf Loch 1 verfehlt, 1 Putt weniger, Wasser + Aus.
    var b = DemoCourse.newRound(date: DateTime(2026, 12, 2));
    b = b.updateHole(0, b.holes[0].setFairway(Fairway.left).removePutt());
    b = b.updateHole(
      1,
      b.holes[1]
          .addPenalty(PenaltyType.water)
          .addPenalty(PenaltyType.outOfBounds),
    );

    final stats = RoundStats.from([a, b]);

    expect(stats.fairwayPercent, 93); // 13 von 14
    expect(stats.puttsPerHole, closeTo(35 / 18, 0.0001));
    expect(stats.penaltiesPerRound, 1.0); // 2 Strafen / 2 Runden
  });

  test('nur Par-3-Löcher: kein Fairway-Wert', () {
    final full = DemoCourse.newRound();
    final r = Round(
      courseName: full.courseName,
      date: full.date,
      holes: full.holes.where((h) => h.par == 3).toList(),
    );

    expect(RoundStats.from([r]).fairwayPercent, isNull);
  });

  test('Verlauf: nach Datum sortiert und auf die letzten begrenzt', () {
    final rounds = [
      for (final day in [5, 1, 4, 2, 3])
        DemoCourse.newRound(date: DateTime(2026, 12, day)),
    ];

    final stats = RoundStats.from(rounds, trendLength: 3);

    expect(stats.trend.map((r) => r.date.day), [3, 4, 5]);
  });
}
