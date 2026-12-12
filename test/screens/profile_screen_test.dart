import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/profile.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/screens/profile_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  Future<void> pumpProfile(
    WidgetTester tester,
    List<Round> rounds, {
    Profile profile = const Profile(),
    VoidCallback? onOpenRounds,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: ProfileScreen(
          profile: profile,
          rounds: rounds,
          onOpenRounds: onOpenRounds ?? () {},
          onOpenSettings: () {},
        ),
      ),
    ),
  );

  testWidgets('ohne Runden: Level 1, nichts verdient', (tester) async {
    await pumpProfile(tester, []);

    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('0 XP gesamt'), findsOneWidget);
    expect(find.text('Noch 200 XP bis Level 2'), findsOneWidget);
    expect(find.text('Abzeichen · 0 von 6'), findsOneWidget);
    expect(find.text('0 erfasst'), findsOneWidget);
  });

  testWidgets('zwei Par-Runden: Level 2 und zwei Abzeichen', (tester) async {
    // 9 Löcher alle Par = 180 XP pro Runde.
    await pumpProfile(tester, [DemoCourse.newRound(), DemoCourse.newRound()]);

    expect(find.text('Level 2'), findsOneWidget);
    expect(find.text('360 XP gesamt'), findsOneWidget);
    expect(find.text('Noch 40 XP bis Level 3'), findsOneWidget);
    // Erste Runde + Par-Serie
    expect(find.text('Abzeichen · 2 von 6'), findsOneWidget);
    expect(find.bySemanticsLabel('Erste Runde, verdient'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Erster Birdie, noch gesperrt'),
      findsOneWidget,
    );
  });

  testWidgets('Abzeichen antippen zeigt Details, × schliesst', (tester) async {
    await pumpProfile(tester, [DemoCourse.newRound()]);

    // Der Test-Bildschirm ist klein (800×600): erst hinscrollen.
    final badge = find.bySemanticsLabel('10 Runden, noch gesperrt');
    await tester.ensureVisible(badge);
    await tester.pumpAndSettle();
    await tester.tap(badge);
    await tester.pumpAndSettle();
    expect(find.text('Erfasse zehn Runden.'), findsOneWidget);
    expect(find.text('1 von 10 Runden'), findsOneWidget);
    expect(find.text('Noch gesperrt. Das schaffst du.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Schliessen'));
    await tester.pumpAndSettle();
    expect(find.text('Erfasse zehn Runden.'), findsNothing);
  });

  testWidgets('Meine Runden ruft den Callback auf', (tester) async {
    var opened = false;
    await pumpProfile(tester, [], onOpenRounds: () => opened = true);

    await tester.tap(find.text('Meine Runden'));
    expect(opened, isTrue);
  });

  testWidgets('Kopf zeigt Name und Handicap', (tester) async {
    await pumpProfile(tester, [
      DemoCourse.newRound(),
    ], profile: const Profile(name: 'Luan', handicap: 27.4));

    expect(find.text('Luan'), findsOneWidget);
    expect(find.text('Handicap 27.4 · 1 Runde'), findsOneWidget);
  });

  testWidgets('ohne Name: "Profil", ohne Handicap: "Kein Handicap"', (
    tester,
  ) async {
    await pumpProfile(tester, []);

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Kein Handicap · 0 Runden'), findsOneWidget);
  });
}
