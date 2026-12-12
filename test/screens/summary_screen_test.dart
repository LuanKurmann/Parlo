import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/progress.dart';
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

  Future<void> pumpSummary(
    WidgetTester tester, {
    List<Round> earlier = const [],
    VoidCallback? onDone,
    bool reduceMotion = false,
  }) {
    final round = playedRound();
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        // MediaQuery überschreiben: simuliert "Bewegung reduzieren".
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: SummaryScreen(
          round: round,
          reward: RoundReward.of(round, earlier: earlier),
          onDone: onDone ?? () {},
        ),
      ),
    );
  }

  testWidgets('zeigt Ergebnis und Statistiken der Runde', (tester) async {
    // Mit einer früheren Runde: kein neues Abzeichen, dessen "1"
    // sonst mit der Zahl der Strafen verwechselt würde.
    await pumpSummary(tester, earlier: [playedRound()]);

    expect(find.text('Runde geschafft!'), findsOneWidget);
    expect(find.text('Testplatz · +1 zum Par'), findsOneWidget);
    expect(find.text('13'), findsOneWidget); // Schläge
    expect(find.text('6'), findsOneWidget); // Putts
    expect(find.text('1/2'), findsOneWidget); // Fairways
    expect(find.text('1'), findsOneWidget); // Strafen
    expect(find.text('Neues Abzeichen'), findsNothing);
  });

  testWidgets('XP zählen hoch bis zum Endwert', (tester) async {
    // Bogey 10 + Par 20 + Par 20 = 50 XP
    await pumpSummary(tester);

    expect(find.text('+0 XP'), findsOneWidget); // Start der Animation
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('+0 XP'), findsNothing); // läuft
    expect(find.text('+50 XP'), findsNothing);

    await tester.pumpAndSettle(); // bis die Animation fertig ist
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
  });

  testWidgets('ohne Animationen sofort der Endwert', (tester) async {
    await pumpSummary(tester, reduceMotion: true);
    await tester.pump();

    expect(find.text('+50 XP'), findsOneWidget);
  });

  testWidgets('Level-Up wird angezeigt', (tester) async {
    // 3 frühere = 150 XP, mit dieser Runde 200: Level-Up.
    await pumpSummary(tester, earlier: List.generate(3, (_) => playedRound()));
    await tester.pumpAndSettle();

    expect(find.text('Level 2 erreicht!'), findsOneWidget);
  });

  testWidgets('erste Runde zeigt das neue Abzeichen', (tester) async {
    await pumpSummary(tester);
    await tester.pumpAndSettle();

    expect(find.text('Neues Abzeichen'), findsOneWidget);
    expect(find.text('Erste Runde'), findsOneWidget);
  });

  testWidgets('Fertig ruft onDone auf', (tester) async {
    var done = false;
    await pumpSummary(tester, onDone: () => done = true);

    await tester.tap(find.text('Fertig'));
    expect(done, isTrue);
  });
}
