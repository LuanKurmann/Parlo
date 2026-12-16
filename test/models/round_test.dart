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

  // "Golfpark Moossee · 18 Loch" / "Heute · 18 Loch" wäre doppelt.
  test('Untertitel nennt die Löcher nur, wenn sie nicht im Namen stehen', () {
    final round = threeHoles();
    expect(round.subtitle('Heute'), 'Heute · 3 Loch');
    final named = Round(
      courseName: 'Kurzplatz · 3 Loch',
      date: round.date,
      holes: round.holes,
    );
    expect(named.subtitle('Heute'), 'Heute');
    // 3 von 18 Löchern gespielt: Die Zahl ist neu.
    final part = Round(
      courseName: 'Golfpark Moossee · 18 Loch',
      date: round.date,
      holes: round.holes,
    );
    expect(part.subtitle('Heute'), 'Heute · 3 Loch');
    // "18 Loch" endet auch auf "8 Loch": nur ganze Angaben zählen.
    final eight = Round(
      courseName: 'Golfpark Moossee · 18 Loch',
      date: round.date,
      holes: [for (var i = 0; i < 8; i++) round.holes.first],
    );
    expect(eight.subtitle('Heute'), 'Heute · 8 Loch');
  });

  test('Untertitel nennt den Abschlag, wenn einer gewählt war', () {
    final round = threeHoles();
    final teed = Round(
      courseName: 'Kurzplatz · 3 Loch',
      date: round.date,
      holes: round.holes,
      tee: '58',
    );
    expect(teed.subtitle('Heute'), 'Heute · Abschlag 58');
    final part = Round(
      courseName: 'Testplatz',
      date: round.date,
      holes: round.holes,
      tee: 'Gelb',
    );
    expect(part.subtitle('Heute'), 'Heute · 3 Loch · Abschlag Gelb');
  });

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
