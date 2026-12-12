import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/screens/round_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  // Baut den Bildschirm in einer Test-App auf. `finished` merkt sich die
  // Runde, die beim Beenden zurückkommt.
  Future<List<Round>> pumpRound(WidgetTester tester, {int holes = 9}) async {
    final finished = <Round>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RoundScreen(
          round: DemoCourse.newRound(holeCount: holes),
          onFinish: finished.add,
          onPause: (_, _) {},
          onChanged: (_, _) {},
        ),
      ),
    );
    return finished;
  }

  testWidgets('zeigt Loch 1 mit Startwerten', (tester) async {
    await pumpRound(tester);

    expect(find.text('Loch 1'), findsOneWidget);
    expect(find.text('Par 4 · 342 m'), findsOneWidget);
    expect(find.text('Par'), findsOneWidget); // Score-Name
    expect(find.text('Fairway'), findsOneWidget);
  });

  testWidgets('+ erhöht die Schläge', (tester) async {
    await pumpRound(tester);

    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump(); // neu zeichnen nach setState

    expect(find.text('5'), findsOneWidget);
    expect(find.text('Bogey'), findsOneWidget);
  });

  testWidgets('Strafschlag erhöht auch die Schläge', (tester) async {
    await pumpRound(tester);

    await tester.tap(find.bySemanticsLabel('Strafschläge mehr'));
    await tester.pump();

    expect(find.text('5'), findsOneWidget); // 4 + 1 Strafschlag
  });

  testWidgets('Nächstes Loch und Zurück', (tester) async {
    await pumpRound(tester);
    expect(find.text('Zurück'), findsNothing); // auf Loch 1 kein Zurück

    await tester.tap(find.text('Nächstes Loch'));
    await tester.pump();
    expect(find.text('Loch 2'), findsOneWidget);
    expect(find.text('Fairway'), findsNothing); // Par 3

    await tester.tap(find.text('Zurück'));
    await tester.pump();
    expect(find.text('Loch 1'), findsOneWidget);
  });

  testWidgets('letztes Loch beendet die Runde', (tester) async {
    final finished = await pumpRound(tester, holes: 2);

    await tester.tap(find.text('Nächstes Loch'));
    await tester.pump();
    expect(find.text('Runde beenden'), findsOneWidget);

    await tester.tap(find.text('Runde beenden'));
    expect(finished, hasLength(1));
    expect(finished.single.totalStrokes, 7); // Par 4 + Par 3
  });

  testWidgets('× pausiert mit aktuellem Loch und Stand', (tester) async {
    (Round, int)? paused;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RoundScreen(
          round: DemoCourse.newRound(),
          onFinish: (_) {},
          onPause: (round, hole) => paused = (round, hole),
          onChanged: (_, _) {},
        ),
      ),
    );

    await tester.tap(find.text('Nächstes Loch'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Runde pausieren'));

    expect(paused, isNotNull);
    final (round, hole) = paused!;
    expect(hole, 1); // Loch 2
    expect(round.holes[1].strokes, 4); // Par 3 + 1
  });

  testWidgets('Fortsetzen startet auf dem gespeicherten Loch', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RoundScreen(
          round: DemoCourse.newRound(),
          initialHoleIndex: 4,
          onFinish: (_) {},
          onPause: (_, _) {},
          onChanged: (_, _) {},
        ),
      ),
    );

    expect(find.text('Loch 5'), findsOneWidget);
  });

  testWidgets('meldet jede Änderung, aber nicht ohne Änderung', (tester) async {
    final changes = <(int strokes, int hole)>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RoundScreen(
          round: DemoCourse.newRound(),
          onFinish: (_) {},
          onPause: (_, _) {},
          onChanged: (round, hole) =>
              changes.add((round.holes[hole].strokes, hole)),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pump();
    // Keine Strafschläge da: "−" ändert nichts und wird nicht gemeldet.
    await tester.tap(find.bySemanticsLabel('Strafschläge weniger'));
    await tester.pump();
    await tester.tap(find.text('Zurück'));
    await tester.pump();

    expect(changes, [(5, 0), (3, 1), (5, 0)]);
  });

  testWidgets('Pfiff kommentiert das Ergebnis des Lochs', (tester) async {
    await pumpRound(tester);
    expect(find.text('Par. Sauber gemacht.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Schlag weniger'));
    await tester.pump();
    expect(find.text('Birdie! Stark gespielt!'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump();
    expect(find.text('Bogey. Passt, weiter gehts.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump();
    expect(find.text('Abhaken. Das nächste Loch wird besser.'), findsOneWidget);
  });
}
