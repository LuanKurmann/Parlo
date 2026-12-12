import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/screens/round_detail_screen.dart';
import 'package:parlo/screens/rounds_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  final today = DateTime(2026, 12, 12, 18);

  // 9 Löcher, Par 36: Loch 1 Birdie, Loch 2 Bogey mit Wasser,
  // Loch 3 Doppelbogey, Fairway auf Loch 4 links.
  Round played({DateTime? date}) {
    var r = DemoCourse.newRound(date: date ?? DateTime(2026, 12, 12, 9));
    r = r.updateHole(0, r.holes[0].removeStroke());
    r = r.updateHole(1, r.holes[1].addPenalty(PenaltyType.water));
    r = r.updateHole(2, r.holes[2].addStroke().addStroke());
    return r.updateHole(3, r.holes[3].setFairway(Fairway.left));
  }

  Widget app(Widget home) => MaterialApp(theme: AppTheme.light, home: home);

  group('RoundDetailScreen', () {
    testWidgets('zeigt Ergebnis und Kennzahlen', (tester) async {
      await tester.pumpWidget(
        app(RoundDetailScreen(round: played(), today: today)),
      );

      expect(find.text('Golfclub Sonnenberg'), findsOneWidget);
      expect(find.text('Heute · 9 Loch'), findsOneWidget);
      expect(find.text('38'), findsOneWidget); // 36 - 1 + 1 + 2
      expect(find.text('+2 zum Par'), findsOneWidget);
      expect(find.text('18'), findsOneWidget); // Putts
      expect(find.text('6/7'), findsOneWidget); // Fairways
    });

    testWidgets('Scorekarte hat ein Feld pro Loch', (tester) async {
      await tester.pumpWidget(
        app(RoundDetailScreen(round: played(), today: today)),
      );

      expect(find.bySemanticsLabel(RegExp(r'^Loch \d+: ')), findsNWidgets(9));
      expect(
        find.bySemanticsLabel('Loch 1: 3 Schläge, Birdie'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Loch 3: 7 Schläge, Doppelbogey'),
        findsOneWidget,
      );
    });

    testWidgets('Loch antippen öffnet den Verlauf', (tester) async {
      await tester.pumpWidget(
        app(RoundDetailScreen(round: played(), today: today)),
      );
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Loch 2: ')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Loch 2 · Par'), findsOneWidget);
      expect(find.text('Wasser'), findsOneWidget);
    });
  });

  group('RoundsScreen', () {
    testWidgets('ohne Runden: Hinweis', (tester) async {
      await tester.pumpWidget(
        app(RoundsScreen(rounds: const [], today: today, onOpenRound: (_) {})),
      );

      expect(find.text('Noch keine Runden'), findsOneWidget);
    });

    testWidgets('listet Runden und öffnet die angetippte', (tester) async {
      final older = played(date: DateTime(2026, 12, 5));
      Round? opened;
      await tester.pumpWidget(
        app(
          RoundsScreen(
            rounds: [played(), older],
            today: today,
            onOpenRound: (r) => opened = r,
          ),
        ),
      );

      expect(find.text('2 RUNDEN'), findsOneWidget);
      expect(find.text('Heute · 9 Loch'), findsOneWidget);
      expect(find.text('Sa, 5. Dez. · 9 Loch'), findsOneWidget);

      await tester.tap(find.text('Sa, 5. Dez. · 9 Loch'));
      expect(opened, same(older));
    });
  });
}
