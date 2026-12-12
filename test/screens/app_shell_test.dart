import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/screens/app_shell.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppShell(today: DateTime(2026, 12, 12)),
      ),
    );
  }

  testWidgets('startet auf Home', (tester) async {
    await pumpApp(tester);

    expect(find.text('SAMSTAG, 12. DEZEMBER'), findsOneWidget);
    expect(find.text('Hoi.'), findsOneWidget);
  });

  testWidgets('Tab-Leiste wechselt die Seite', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Plätze'));
    await tester.pump();
    expect(find.text('Kommt bald.'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pump();
    expect(find.text('Hoi.'), findsOneWidget);
  });

  testWidgets('Kachel Abzeichen öffnet das Profil', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Abzeichen'));
    await tester.pump();
    // "Profil" steht jetzt zweimal: als Titel und in der Tab-Leiste.
    expect(find.text('Profil'), findsNWidgets(2));
  });

  testWidgets('ganze Runde: Home -> Runde -> Zusammenfassung -> Home', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Runde starten  →'));
    // pumpAndSettle wartet, bis die Übergangs-Animation fertig ist.
    await tester.pumpAndSettle();
    expect(find.text('Loch 1'), findsOneWidget);

    // Alle 9 Löcher mit den Startwerten durchspielen.
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    expect(find.text('Runde geschafft!'), findsOneWidget);

    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();
    expect(find.text('Hoi.'), findsOneWidget);
  });

  testWidgets('ohne Runden: Hinweis statt Liste', (tester) async {
    await pumpApp(tester);

    expect(
      find.text('Noch keine Runden. Starte deine erste, ich zähle mit.'),
      findsOneWidget,
    );
  });

  testWidgets('fertige Runde erscheint unter "Letzte Runde"', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();

    expect(find.text('Golfclub Sonnenberg'), findsOneWidget);
    expect(find.text('Heute · 9 Loch'), findsOneWidget);
    expect(find.text('36'), findsOneWidget); // alles Par: 36 Schläge
  });

  testWidgets('pausieren und fortsetzen', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Runde pausieren'));
    await tester.pumpAndSettle();

    expect(find.text('Deine Runde läuft noch: Loch 2 von 9.'), findsOneWidget);

    await tester.tap(find.text('Runde fortsetzen  →'));
    await tester.pumpAndSettle();
    expect(find.text('Loch 2'), findsOneWidget);
  });

  testWidgets('Neue Runde bei pausierter Runde fragt nach', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Runde pausieren'));
    await tester.pumpAndSettle();

    // Abbrechen: Die pausierte Runde bleibt.
    await tester.tap(find.text('Neue Runde'));
    await tester.pumpAndSettle();
    expect(find.text('Pausierte Runde verwerfen?'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(find.text('Runde fortsetzen  →'), findsOneWidget);

    // Verwerfen: Neue Runde startet auf Loch 1.
    await tester.tap(find.text('Neue Runde'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verwerfen'));
    await tester.pumpAndSettle();
    expect(find.text('Loch 1'), findsOneWidget);
  });

  testWidgets('Zurück-Geste pausiert statt die Runde zu verlieren', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();

    // Simuliert "Zurück" vom System (Android-Taste bzw. Geste).
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Deine Runde läuft noch: Loch 2 von 9.'), findsOneWidget);
  });
}
