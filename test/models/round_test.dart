import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';

void main() {
  // Drei Löcher: Par 4, Par 3, Par 5 -> Par 12
  Round threeHoles() => Round(
    courseName: 'Testplatz',
    date: DateTime(2026, 12, 12),
    holes: [
      HoleScore.start(number: 1, par: 4, lengthMeters: 342),
      HoleScore.start(number: 2, par: 3, lengthMeters: 148),
      HoleScore.start(number: 3, par: 5, lengthMeters: 465),
    ],
  );

  test('Summen am Start', () {
    final round = threeHoles();
    expect(round.totalPar, 12);
    expect(round.totalStrokes, 12);
    expect(round.toPar, 0);
    expect(round.totalPutts, 6);
    expect(round.penaltyStrokes, 0);
  });

  test('Fairways zählen nur Par 4 und Par 5', () {
    final round = threeHoles();
    expect(round.fairwayHoles, 2);
    expect(round.fairwaysHit, 2);

    final missed = round.updateHole(0, round.holes[0].setFairway(Fairway.left));
    expect(missed.fairwaysHit, 1);
  });

  test('updateHole ändert nur das eine Loch', () {
    final round = threeHoles();
    final updated = round.updateHole(
      1,
      round.holes[1].addPenalty(PenaltyType.water),
    );

    expect(updated.totalStrokes, 13);
    expect(updated.toPar, 1);
    expect(updated.penaltyStrokes, 1);
    expect(round.totalStrokes, 12); // Original unverändert
  });
}
