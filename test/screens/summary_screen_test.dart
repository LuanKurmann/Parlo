import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/screens/summary_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  // Runde mit drei Löchern (Par 4, 3, 5):
  // Loch 1: Bogey mit Wasser, Fairway links. Loch 2 und 3: Par.
  Round playedRound() => Round(
    courseName: 'Testplatz',
    date: DateTime(2026, 12, 12),
    holes: [
      HoleScore.start(
        number: 1,
        par: 4,
        lengthMeters: 342,
      ).addPenalty(PenaltyType.water).setFairway(Fairway.left),
      HoleScore.start(number: 2, par: 3, lengthMeters: 148),
      HoleScore.start(number: 3, par: 5, lengthMeters: 465),
    ],
  );

  testWidgets('zeigt Ergebnis und Statistiken der Runde', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SummaryScreen(round: playedRound(), onDone: () {}),
      ),
    );

    expect(find.text('Runde geschafft!'), findsOneWidget);
    expect(find.text('Testplatz · +1 zum Par'), findsOneWidget);
    expect(find.text('13'), findsOneWidget); // Schläge
    expect(find.text('6'), findsOneWidget); // Putts
    expect(find.text('1/2'), findsOneWidget); // Fairways
    expect(find.text('1'), findsOneWidget); // Strafen
  });

  testWidgets('Fertig ruft onDone auf', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SummaryScreen(round: playedRound(), onDone: () => done = true),
      ),
    );

    await tester.tap(find.text('Fertig'));
    expect(done, isTrue);
  });
}
