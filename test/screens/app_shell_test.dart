import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parlo/data/club_repository.dart';
import 'package:parlo/data/course_catalog.dart';
import 'package:parlo/data/course_repository.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/data/osm/overpass_client.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/data/profile_repository.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/data/settings_repository.dart';
import 'package:parlo/models/course_summary.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/profile.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/screens/app_shell.dart';
import 'package:parlo/widgets/circle_back_button.dart';
import 'package:parlo/services/location_service.dart';
import 'package:parlo/theme/app_theme.dart';
import 'package:parlo/widgets/hole_map.dart';

import '../fakes/fake_location_service.dart';

void main() {
  late AppDatabase db;
  late RoundRepository repository;
  late ProfileRepository profiles;
  late SettingsRepository settings;
  late FakeLocationService location;

  /// Was AppShell zur Einstellung "Animationen" gemeldet hat.
  late List<bool> animationReports;

  // Jeder Test bekommt eine eigene, leere Datenbank im Arbeitsspeicher.
  // Das Onboarding gilt als erledigt (leeres Profil), damit die Tests
  // direkt auf Home starten. Die Onboarding-Tests löschen es wieder.
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    animationReports = [];
    repository = RoundRepository(db);
    profiles = ProfileRepository(db);
    settings = SettingsRepository(db);
    // Standort in Bern, aber noch nicht freigegeben.
    location = FakeLocationService(position: const GeoPoint(46.95, 7.45));
    addTearDown(db.close);
    await profiles.save(const Profile());
  });

  /// [bundled]: Plätze, die mit der App ausgeliefert werden (wie
  /// `BundledCourses`). Dann ist Overpass offline: jede Anfrage scheitert.
  Future<void> pumpApp(
    WidgetTester tester, {
    Future<CourseDetails?> Function(List<String> osmIds)? bundled,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppShell(
          repository: repository,
          profileRepository: profiles,
          settingsRepository: settings,
          catalog: _TestCatalog(),
          locationService: location,
          clubRepository: ClubRepository(db),
          courseRepository: CourseRepository(
            db,
            overpass: OverpassClient(
              // Statt Internet: die gespeicherten Moossee-Daten.
              client: MockClient(
                (_) async => bundled != null
                    ? throw const SocketException('offline')
                    : http.Response.bytes(utf8.encode(_moossee), 200),
              ),
              wait: (_) async {},
            ),
            bundled: bundled,
          ),
          today: DateTime(2026, 12, 12),
          onAnimationsChanged: animationReports.add,
          deleteAllData: db.deleteEverything,
        ),
      ),
    );
    // Warten, bis die Runden aus der Datenbank geladen sind.
    await tester.pumpAndSettle();
  }

  /// Startet eine Runde auf Moossee (18 Loch, Löcher 1–9).
  /// Beim ersten Mal über den Tab "Plätze" und die Platz-Seite, danach
  /// über "Wieder auf diesem Platz?".
  Future<void> startRound(WidgetTester tester) async {
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    final again = find.text('Anderen Platz wählen').evaluate().isNotEmpty;
    if (!again) {
      await tester.tap(find.text('Golfpark Moossee'));
      await tester.pumpAndSettle();
    }
    final start = find.text(again ? 'Runde starten' : 'Runde hier starten');
    // Die Liste baut nur, was nahe am sichtbaren Bereich liegt. Deshalb
    // schrittweise scrollen, bis der Knopf existiert und sichtbar ist.
    await tester.scrollUntilVisible(
      start,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('1–9'));
    await tester.pump();
    await tester.tap(start);
    await tester.pumpAndSettle();
  }

  /// Simuliert einen Neustart: App komplett entfernen und neu aufbauen,
  /// mit derselben Datenbank.
  Future<void> restartApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester);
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
    expect(find.text('Platz oder Ort suchen'), findsOneWidget);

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

    // Erste Runde: Platz über den Tab "Plätze" wählen.
    await startRound(tester);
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

    // Zweite Runde: Die App schlägt den letzten Platz vor.
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    expect(find.text('Wieder auf Golfpark Moossee?'), findsOneWidget);
    expect(find.text('18 Loch'), findsOneWidget);

    // "Anderen Platz wählen" führt zum Tab "Plätze".
    await tester.scrollUntilVisible(
      find.text('Anderen Platz wählen'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Anderen Platz wählen'));
    await tester.pumpAndSettle();
    expect(find.text('Platz oder Ort suchen'), findsOneWidget);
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

    await startRound(tester);
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();

    expect(find.text('Golfpark Moossee · 18 Loch'), findsOneWidget);
    expect(find.text('Heute · 9 Loch'), findsOneWidget);
    expect(find.text('36'), findsOneWidget); // alles Par: 36 Schläge
  });

  testWidgets('pausieren und fortsetzen', (tester) async {
    await pumpApp(tester);

    await startRound(tester);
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

    await startRound(tester);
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

    // Verwerfen: Noch keine fertige Runde auf einem echten Platz, also
    // geht es zur Platzwahl.
    await tester.tap(find.text('Neue Runde'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verwerfen'));
    await tester.pumpAndSettle();
    expect(find.text('Platz oder Ort suchen'), findsOneWidget);
  });

  testWidgets('Zurück-Geste pausiert statt die Runde zu verlieren', (
    tester,
  ) async {
    await pumpApp(tester);

    await startRound(tester);
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();

    // Simuliert "Zurück" vom System (Android-Taste bzw. Geste).
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Deine Runde läuft noch: Loch 2 von 9.'), findsOneWidget);
  });

  testWidgets('fertige Runde ist nach einem Neustart noch da', (tester) async {
    await pumpApp(tester);

    await startRound(tester);
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();

    await restartApp(tester);

    expect(find.text('Golfpark Moossee · 18 Loch'), findsOneWidget);
    expect(find.text('Heute · 9 Loch'), findsOneWidget);
  });

  testWidgets('pausierte Runde ist nach einem Neustart noch da', (
    tester,
  ) async {
    await pumpApp(tester);

    await startRound(tester);
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Runde pausieren'));
    await tester.pumpAndSettle();

    await restartApp(tester);

    expect(find.text('Deine Runde läuft noch: Loch 3 von 9.'), findsOneWidget);
    await tester.tap(find.text('Runde fortsetzen  →'));
    await tester.pumpAndSettle();
    expect(find.text('Loch 3'), findsOneWidget);
    expect(find.text('6'), findsOneWidget); // Par 5 + 1 Schlag
  });

  testWidgets('laufende Runde ohne Pause überlebt einen Neustart', (
    tester,
  ) async {
    await pumpApp(tester);

    await startRound(tester);
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pumpAndSettle();

    // Kein × und keine Zurück-Geste: Die App "stürzt einfach ab".
    await restartApp(tester);

    expect(find.text('Deine Runde läuft noch: Loch 2 von 9.'), findsOneWidget);
    await tester.tap(find.text('Runde fortsetzen  →'));
    await tester.pumpAndSettle();
    expect(find.text('5'), findsOneWidget); // Par 4 + 1
  });

  testWidgets('frisch gestartete Runde ohne Eingabe überlebt einen Neustart', (
    tester,
  ) async {
    await pumpApp(tester);
    await startRound(tester);
    await restartApp(tester);

    expect(find.text('Deine Runde läuft noch: Loch 1 von 9.'), findsOneWidget);
  });

  testWidgets('Kartenansicht bleibt nach einem Neustart', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await startRound(tester);
    expect(find.bySemanticsLabel('Karte von Loch 1'), findsNothing);
    await tester.tap(find.text('Karte'));
    await tester.pumpAndSettle();

    await restartApp(tester);
    await tester.tap(find.text('Runde fortsetzen  →'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Karte von Loch 1'), findsOneWidget);
  });

  testWidgets('Letzte Runde und "Alle Runden" öffnen die Details', (
    tester,
  ) async {
    await pumpApp(tester);

    await startRound(tester);
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();

    // Letzte Runde antippen -> Detail
    await tester.tap(find.text('Golfpark Moossee · 18 Loch'));
    await tester.pumpAndSettle();
    expect(find.text('ERGEBNIS'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();

    // "Alle Runden" -> Liste -> Detail
    await tester.tap(find.text('Alle Runden ›'));
    await tester.pumpAndSettle();
    expect(find.text('Meine Runden'), findsOneWidget);
    expect(find.text('1 RUNDE'), findsOneWidget);

    await tester.tap(find.text('Golfpark Moossee · 18 Loch'));
    await tester.pumpAndSettle();
    expect(find.text('ERGEBNIS'), findsOneWidget);
  });

  testWidgets('Yards in den Einstellungen gelten auf der Scorecard', (
    tester,
  ) async {
    await pumpApp(tester);

    await startRound(tester);
    expect(find.text('Par 4 · 321 m'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Runde pausieren'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yards'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();

    // Nach einem Neustart ist die Einstellung noch da.
    await restartApp(tester);
    await tester.tap(find.text('Runde fortsetzen  →'));
    await tester.pumpAndSettle();
    expect(find.text('Par 4 · 351 yd'), findsOneWidget); // 321 / 0.9144
  });

  testWidgets('Laden scheitert: Hinweis statt ewiger Ladeanzeige', (
    tester,
  ) async {
    final failing = _FailingSettings(db, failLoads: 1);
    settings = failing;
    await pumpApp(tester);
    expect(find.text('Hoppla.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Beim zweiten Versuch klappt es.
    await tester.tap(find.text('Nochmals versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('Hoppla.'), findsNothing);
    expect(find.text('Runde starten  →'), findsOneWidget);
  });

  testWidgets('Speichern scheitert: die App sagt es', (tester) async {
    settings = _FailingSettings(db, failSaves: true);
    await pumpApp(tester);
    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yards'));
    await tester.pump();
    expect(find.textContaining('Speichern hat nicht geklappt'), findsOneWidget);
  });

  testWidgets('Name und Handicap in den Einstellungen ändern', (tester) async {
    await pumpApp(tester);
    expect(find.text('Hoi.'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Anna ');
    // Handicap einschalten: beginnt bei 36.0, zweimal + gibt 36.2.
    await tester.tap(find.text('Noch kein Handicap'));
    await tester.pump();
    expect(find.text('36.0'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Handicap mehr'));
    await tester.tap(find.bySemanticsLabel('Handicap mehr'));
    await tester.pump();
    expect(find.text('36.2'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();
    // Leerzeichen am Ende ist weg.
    expect(find.text('Anna'), findsOneWidget);
    expect(find.textContaining('Handicap 36.2 · '), findsOneWidget);

    // Nach einem Neustart noch da.
    await restartApp(tester);
    expect(find.text('Hoi Anna.'), findsOneWidget);
  });

  testWidgets('langer Name: Home grüsst mit dem Vornamen', (tester) async {
    await profiles.save(const Profile(name: 'Anna Maria von Wattenwyl'));
    await pumpApp(tester);
    expect(find.text('Hoi Anna.'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pump();
    final name = tester.widget<Text>(find.text('Anna Maria von Wattenwyl'));
    expect(name.maxLines, 2);
  });

  testWidgets('Plus-Handicap einstellen und anzeigen', (tester) async {
    await profiles.save(const Profile(handicap: 0.1));
    await pumpApp(tester);
    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();

    // Unter 0 geht es mit Plus weiter: 0.1, 0.0, +0.1.
    await tester.tap(find.bySemanticsLabel('Handicap weniger'));
    await tester.tap(find.bySemanticsLabel('Handicap weniger'));
    await tester.pump();
    expect(find.text('+0.1'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Handicap +0.1 · '), findsOneWidget);
    expect((await profiles.load())!.handicap, -0.1);
  });

  testWidgets('Einstellung 9 Löcher wählt auf Moossee 1–9 vor', (tester) async {
    await settings.save(const Settings(nineHoles: true));
    await pumpApp(tester);
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Golfpark Moossee'));
    await tester.pumpAndSettle();
    final start = find.text('Runde hier starten');
    await tester.scrollUntilVisible(
      start,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    // Ohne auf "1–9" zu tippen.
    await tester.tap(start);
    await tester.pumpAndSettle();

    final paused = await repository.loadPausedRound();
    expect(paused!.round.holes, hasLength(9));
  });

  testWidgets('Abschlag: anlegen, Runde damit, beim nächsten Mal vorgewählt', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Golfpark Moossee'));
    await tester.pumpAndSettle();

    Future<void> addTee(String name) async {
      // Der Knopf „+ Abschlag“ (die Überschrift heisst „ABSCHLAG“).
      final add = find.text('Abschlag');
      await tester.scrollUntilVisible(
        add,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        name,
      );
      // Ein Bild weiter: Erst dann ist „Speichern“ eingeschaltet.
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Speichern'));
      await tester.pumpAndSettle();
    }

    await addTee('58');
    final start = find.text('Runde hier starten');
    await tester.scrollUntilVisible(
      start,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('1–9'));
    await tester.pump();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect((await repository.loadPausedRound())!.round.tee, '58');

    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();

    // Wieder auf Moossee: 58 ist vorgewählt, der Abschlag gespeichert.
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Abschlag 58'), findsOneWidget);

    // Neuer Abschlag direkt beim Start, landet beim Platz.
    await addTee('54');
    expect(find.textContaining('Abschlag 54'), findsOneWidget);
    final course = await CourseRepository(db)
        .loadSaved(['way/164019638', 'way/335066640']);
    expect([for (final t in course!.layouts.first.tees) t.name], ['58', '54']);

    final again = find.text('Runde starten');
    await tester.scrollUntilVisible(
      again,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect((await repository.loadPausedRound())!.round.tee, '54');
  });

  testWidgets('Animationen ausschalten wird gemeldet und gemerkt', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(animationReports, [true]); // beim Laden

    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    // ensureVisible statt scrollUntilVisible: Das Namensfeld hat einen
    // eigenen Scrollbereich, ".last" würde den erwischen.
    await tester.ensureVisible(find.text('Animationen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Animationen'));
    await tester.pump();
    expect(animationReports.last, isFalse);

    await restartApp(tester);
    expect(animationReports.last, isFalse);
  });

  testWidgets('Einführung erneut ansehen, mit dem Profil vorausgefüllt', (
    tester,
  ) async {
    await profiles.save(const Profile(name: 'Anna', handicap: 20));
    await pumpApp(tester);
    await tester.tap(find.text('Profil'));
    await tester.pump();
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    // ensureVisible statt scrollUntilVisible: Das Namensfeld hat einen
    // eigenen Scrollbereich, ".last" würde den erwischen.
    await tester.ensureVisible(find.text('Einführung erneut ansehen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Einführung erneut ansehen'));
    await tester.pumpAndSettle();

    expect(find.text('Hoi, ich bin Pfiff!'), findsOneWidget);
    await tester.tap(find.text('Los gehts'));
    await tester.pumpAndSettle();
    expect(find.text('20.0'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Anna Muster');
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zur App'));
    await tester.pumpAndSettle();

    // Zurück im Profil (die Einstellungen wurden ersetzt).
    expect(find.text('Anna Muster'), findsOneWidget);
    expect(find.text('Einstellungen'), findsNothing);
  });

  group('Rechtliches', () {
    // Der Scrollbereich der Liste auf der obersten Seite. Nicht irgendeiner:
    // Textfelder und SelectableText haben eigene.
    Finder pageList() => find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first;

    Future<void> openSettings(WidgetTester tester, String row) async {
      await tester.tap(find.text('Profil'));
      await tester.pump();
      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      // Die Liste baut Zeilen erst, wenn sie ins Bild kommen. Gezielt die
      // Liste der Einstellungen scrollen, nicht das Namensfeld darin.
      await tester.scrollUntilVisible(
        find.text(row),
        300,
        scrollable: pageList(),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Datenschutz, Impressum und Lizenzen', (tester) async {
      await pumpApp(tester);
      await openSettings(tester, 'Datenschutz');
      await tester.tap(find.text('Datenschutz'));
      await tester.pumpAndSettle();
      expect(find.text('Verantwortlich'), findsOneWidget);
      expect(find.textContaining('luan@kurmann.dev'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Stand:'),
        300,
        scrollable: pageList(),
      );
      // Der Zurück-Knopf oben ist weggescrollt (und abgebaut): direkt
      // über den Navigator zurück.
      Navigator.of(tester.element(pageList())).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Impressum'));
      await tester.pumpAndSettle();
      expect(find.text('Haftung'), findsOneWidget);
      await tester.tap(find.byType(CircleBackButton).last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lizenzen und Quellen'));
      await tester.pumpAndSettle();
      expect(find.text('Parlo'), findsWidgets);
    });

    testWidgets('Alle Daten löschen: erst nach Rückfrage, dann wie neu', (
      tester,
    ) async {
      await profiles.save(const Profile(name: 'Anna', handicap: 20));
      await pumpApp(tester);
      await startRound(tester); // speichert sofort eine pausierte Runde
      await tester.tap(find.bySemanticsLabel('Runde pausieren'));
      await tester.pumpAndSettle();
      expect(await repository.loadPausedRound(), isNotNull);

      await openSettings(tester, 'Alle Daten löschen');
      await tester.tap(find.text('Alle Daten löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Alle Daten löschen?'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(await profiles.load(), isNotNull); // nichts passiert

      await tester.tap(find.text('Alle Daten löschen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alles löschen'));
      await tester.pumpAndSettle();

      // Wie nach der Installation: Einführung, Datenbank leer.
      expect(find.text('Hoi, ich bin Pfiff!'), findsOneWidget);
      expect(await profiles.load(), isNull);
      expect(await repository.loadPausedRound(), isNull);
      expect(await repository.loadFinishedRounds(), isEmpty);
    });
  });

  testWidgets('Standort freigeben zeigt die Entfernung', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Plätze'));
    await tester.pump();

    expect(find.text('Standort freigeben'), findsOneWidget);
    await tester.tap(find.text('Standort freigeben'));
    await tester.pumpAndSettle();

    expect(location.requests, 1);
    expect(location.access, LocationAccess.granted);
    expect(find.text('Standort freigeben'), findsNothing);
    expect(find.text('7.8 km'), findsOneWidget); // Bern – Moossee
  });

  testWidgets('Runde auf Moossee zeigt die Distanz zum Grün', (tester) async {
    await pumpApp(tester);
    await startRound(tester);

    // Beim Start wurde nach dem Standort gefragt.
    expect(location.requests, 1);
    expect(find.text('Suche GPS …'), findsOneWidget);

    location.controller.add(const GeoPoint(46.95, 7.45)); // noch in Bern
    await tester.pump();
    expect(find.text('Zu weit weg vom Grün'), findsOneWidget);
  });

  testWidgets('Karte zeigt das Loch, Schläge zählen weiter', (tester) async {
    await pumpApp(tester);
    await startRound(tester);
    expect(find.byType(HoleMap), findsNothing);

    await tester.tap(find.text('Karte'));
    await tester.pump();
    expect(find.byType(HoleMap), findsOneWidget);
    expect(find.bySemanticsLabel('Karte von Loch 1'), findsOneWidget);
    expect(find.text('Putts'), findsNothing); // nur in der Scorecard

    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump();
    expect(find.text('5'), findsOneWidget);

    // Ziel setzen, dann beim nächsten Loch ist es wieder weg.
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('Karte von Loch 1')),
    );
    await tester.pump();
    expect(find.textContaining('bis Grün.'), findsOneWidget);

    // Die Ansicht bleibt beim nächsten Loch.
    await tester.tap(find.text('Nächstes Loch'));
    await tester.pump();
    expect(find.bySemanticsLabel('Karte von Loch 2'), findsOneWidget);
    expect(find.textContaining('bis Grün.'), findsNothing);

    await tester.tap(find.text('Scorecard'));
    await tester.pump();
    expect(find.text('Putts'), findsOneWidget);
  });

  // Seit die Plätze mitgeliefert werden, liegt Moossee nicht mehr in der
  // Datenbank. Die Runde muss die Karte trotzdem finden, ohne Internet.
  testWidgets('mitgelieferter Platz: Runde mit Karte und GPS, offline', (
    tester,
  ) async {
    final moossee = parseCourse(
      jsonDecode(_moossee) as Map<String, dynamic>,
      name: 'Golfpark Moossee',
      osmIds: const ['way/164019638', 'way/335066640'],
    );
    await pumpApp(tester, bundled: (_) async => moossee);
    await startRound(tester);

    expect(find.text('Karte'), findsOneWidget);
    expect(find.text('Suche GPS …'), findsOneWidget);
    await tester.tap(find.text('Karte'));
    await tester.pump();
    expect(find.bySemanticsLabel('Karte von Loch 1'), findsOneWidget);

    // Fertig spielen. "Runde starten" bietet danach denselben Platz an.
    await tester.tap(find.text('Scorecard'));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    expect(find.text('Wieder auf Golfpark Moossee?'), findsOneWidget);
  });

  testWidgets('Schlag per Ziel erfassen und speichern', (tester) async {
    // Höher als 800×600, damit die Kartenansicht nicht scrollt. Breit
    // bleibt sie, weil die Testschrift (jeder Buchstabe ein Quadrat)
    // breiter ist als die echte Schrift.
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await startRound(tester);
    await tester.tap(find.text('Karte'));
    await tester.pump();

    // Ziel mitten auf dem Fairway, Schläger wählen, Ball liegt hier.
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('Karte von Loch 1')),
    );
    await tester.pump();
    await tester.tap(find.text('Schläger · Vorschlag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eisen 7').last); // im Auswahlblatt
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ball liegt hier'));
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Ball liegt hier'), findsNothing); // Ziel weg

    // Laufend gespeichert: Die pausierte Runde enthält den Schlag.
    final saved = (await repository.loadPausedRound())!.round.holes.first;
    expect(saved.shots.single.club, Club.iron7);
    expect(saved.shots.single.meters, greaterThan(50));
  });

  testWidgets('erster Schlag vom Abschlag: Lage wird für ihn gemerkt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    location.access = LocationAccess.granted;
    await pumpApp(tester);
    await tester.tap(find.text('Runde starten  →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Golfpark Moossee'));
    await tester.pumpAndSettle();

    // Abschlag „54“ anlegen (ist danach gewählt) und Runde starten.
    final add = find.text('Abschlag');
    await tester.scrollUntilVisible(
      add,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '54',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Speichern'));
    await tester.pumpAndSettle();
    final start = find.text('Runde hier starten');
    await tester.scrollUntilVisible(
      start,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(start);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karte'));
    await tester.pump();

    // Auf dem vorderen Abschlag von Loch 1 (Mitte 47.027829 / 7.464548),
    // dann beim Ball auf dem Fairway.
    location.controller.add(const GeoPoint(47.02783, 7.46455));
    await tester.pump();
    location.controller.add(const GeoPoint(47.0270, 7.4657));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
    await tester.pumpAndSettle();

    final course = await CourseRepository(db)
        .loadSaved(['way/164019638', 'way/335066640']);
    final tee = course!.layouts.first.tee('54')!;
    expect(
      tee.positions[1]!.distanceTo(const GeoPoint(47.027829, 7.464548)),
      lessThan(1),
    );
    // Die Länge ab „54“ kommt jetzt aus dieser Lage: kürzer als die
    // OSM-Linie (321 m), weil der Abschlag 22 m weiter vorne liegt.
    expect(course.layouts.first.lengthFor(1, tee), lessThan(321));

    // Schlag zurücknehmen und vom hintersten Abschlag nochmals: Die
    // schon bekannte Lage bleibt, gelernt wird nur einmal.
    await tester.tap(find.textContaining('Rückgängig'));
    await tester.pumpAndSettle();
    location.controller.add(const GeoPoint(47.027894, 7.464266));
    await tester.pump();
    location.controller.add(const GeoPoint(47.0270, 7.4657));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
    await tester.pumpAndSettle();
    final again = await CourseRepository(db)
        .loadSaved(['way/164019638', 'way/335066640']);
    expect(again!.layouts.first.tee('54')!.positions[1], tee.positions[1]);
  });

  testWidgets('Bag im Profil bestimmt die Schläger auf der Karte', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('13 Schläger'), findsOneWidget);
    await tester.tap(find.text('Mein Bag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Driver'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();
    expect(find.text('12 Schläger'), findsOneWidget);
    // Gespeichert:
    expect(await ClubRepository(db).loadBag(), hasLength(12));

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await startRound(tester);
    await tester.tap(find.text('Karte'));
    await tester.pump();
    await tester.tap(find.text('Schläger · Vorschlag'));
    await tester.pumpAndSettle();
    expect(find.text('Holz 3'), findsWidgets);
    expect(find.text('Driver'), findsNothing);
  });

  testWidgets('Platz öffnen lädt die Details aus OSM', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Plätze'));
    await tester.pump();
    await tester.tap(find.text('Golfpark Moossee'));
    await tester.pumpAndSettle();

    expect(find.text('18 Loch'), findsOneWidget);
    expect(find.text('72'), findsOneWidget); // Par

    // Zweiter Platz der Anlage.
    await tester.tap(find.text('9 Loch'));
    await tester.pump();
    expect(find.text('35'), findsOneWidget); // 5+4+3+4+3+4+5+3+4
  });

  testWidgets('Statistik zählt beendete Runden mit', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Statistik').last); // Tab, nicht die Kachel
    await tester.pump();
    expect(find.textContaining('Noch keine Zahlen'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pump();
    await startRound(tester);
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Runde beenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Statistik').last);
    await tester.pump();
    expect(find.text('100 %'), findsOneWidget);
  });

  group('Onboarding', () {
    // Wie eine frische Installation: kein Profil gespeichert.
    setUp(() => db.delete(db.profiles).go());

    testWidgets('erster Start zeigt das Onboarding', (tester) async {
      await pumpApp(tester);

      expect(find.text('Hoi, ich bin Pfiff!'), findsOneWidget);
      expect(find.text('Hoi.'), findsNothing);
    });

    testWidgets('Name und Handicap landen auf Home und im Profil', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.text('Los gehts'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Luan');
      // 36.0 -> 35.8
      await tester.tap(find.bySemanticsLabel('Handicap weniger'));
      await tester.tap(find.bySemanticsLabel('Handicap weniger'));
      await tester.pump();
      expect(find.text('35.8'), findsOneWidget);

      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      expect(find.text('So läufts'), findsOneWidget);
      await tester.tap(find.text('Zur App'));
      await tester.pumpAndSettle();

      expect(find.text('Hoi Luan.'), findsOneWidget);
      await tester.tap(find.text('Profil'));
      await tester.pump();
      expect(find.text('Luan'), findsOneWidget);
      expect(find.text('Handicap 35.8 · 0 Runden'), findsOneWidget);

      // Gespeichert: nach einem Neustart kein Onboarding mehr.
      await restartApp(tester);
      expect(find.text('Hoi Luan.'), findsOneWidget);
    });

    testWidgets('ohne Name und ohne Handicap', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Los gehts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Noch kein Handicap'));
      await tester.pump();
      expect(find.bySemanticsLabel('Handicap mehr'), findsNothing);
      await tester.tap(find.text('Weiter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zur App'));
      await tester.pumpAndSettle();

      expect(find.text('Hoi.'), findsOneWidget);
      expect((await profiles.load())!.handicap, isNull);
    });

    testWidgets('Zurück-Geste geht eine Seite zurück', (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text('Los gehts'));
      await tester.pumpAndSettle();
      expect(find.text('Weiter'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Los gehts'), findsOneWidget);
    });

    testWidgets('gedrückt halten zählt weiter', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Los gehts'));
      await tester.pumpAndSettle();

      // Finger auflegen, 2 Sekunden halten, loslassen.
      final gesture = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Handicap mehr')),
      );
      await tester.pump(const Duration(seconds: 2));
      await gesture.up();
      await tester.pump();

      // Nach 0.5 s beginnt das Wiederholen alle 80 ms, erst in 0.1er-,
      // dann in 1er-Schritten: deutlich mehr als nur ein paar Zehntel.
      final shown = double.parse(
        tester.widget<Text>(find.textContaining(RegExp(r'^\d+\.\d$'))).data!,
      );
      expect(shown, greaterThan(40));
      expect(shown, lessThanOrEqualTo(54));
    });
  });
}

/// Ersatz für die echte Platzliste. Das Lesen einer Asset-Datei wird in
/// `testWidgets` (simulierte Uhr) nicht immer fertig; die echte Datei
/// prüft course_catalog_test.dart.
class _TestCatalog extends CourseCatalog {
  @override
  Future<List<CourseSummary>> load() async => const [
    CourseSummary(
      name: 'Golfpark Moossee',
      place: 'Münchenbuchsee',
      latitude: 47.02,
      longitude: 7.46,
      osmIds: ['way/164019638', 'way/335066640'],
    ),
  ];
}

final _moossee = File('test/fixtures/moossee_overpass.json').readAsStringSync();

/// Einstellungen, deren Laden die ersten [failLoads] Male scheitert und
/// deren Speichern bei [failSaves] immer scheitert (wie bei vollem
/// Speicher).
class _FailingSettings extends SettingsRepository {
  _FailingSettings(super.db, {this.failLoads = 0, this.failSaves = false});

  int failLoads;
  final bool failSaves;

  @override
  Future<Settings> load() async {
    if (failLoads > 0) {
      failLoads--;
      throw StateError('Datenbank kaputt');
    }
    return super.load();
  }

  @override
  Future<void> save(Settings settings) async {
    if (failSaves) throw StateError('Speicher voll');
    return super.save(settings);
  }
}
