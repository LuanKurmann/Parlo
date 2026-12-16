import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/osm/overpass_client.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/course_summary.dart';
import 'package:parlo/models/course_tee.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/round_start.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/screens/course_detail_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  const summary = CourseSummary(
    name: 'Testplatz',
    place: 'Bern',
    latitude: 47,
    longitude: 7.5,
    osmIds: ['way/1'],
  );

  /// Ein kleiner 9-Loch-Platz, bei dem Loch 2 fehlt und Loch 3 kein Par hat.
  CourseDetails course() {
    CourseHole hole(int n, int? par) => CourseHole(
      number: n,
      par: par,
      line: [GeoPoint(47, 7.5), GeoPoint(47.003, 7.5)], // ca. 334 m
    );
    return CourseDetails(
      name: 'Testplatz',
      features: const [],
      layouts: [
        CourseLayout(
          name: 'Testplatz',
          boundary: const [
            GeoPoint(46.99, 7.49),
            GeoPoint(46.99, 7.51),
            GeoPoint(47.01, 7.51),
            GeoPoint(47.01, 7.49),
          ],
          holes: [
            hole(1, 4),
            hole(3, null),
            for (var n = 4; n <= 9; n++) hole(n, 4),
          ],
        ),
      ],
    );
  }

  /// Text nur im unteren Fenster suchen, nicht in der Liste dahinter.
  Finder inSheet(String text) =>
      find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

  Future<List<CourseDetails>> pump(
    WidgetTester tester,
    Future<CourseDetails> Function() load, {
    DistanceUnit unit = DistanceUnit.meters,
    Future<CourseDetails> Function()? reload,
    String? initialTee,
    void Function(CourseDetails, CourseLayout, HoleSelection, CourseTee?)?
    onStartRound,
  }) async {
    final saved = <CourseDetails>[];
    // Hoch genug, dass Abschläge und alle Löcher Platz haben (ListView
    // baut nur, was sichtbar ist).
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CourseDetailScreen(
          summary: summary,
          load: load,
          onSave: saved.add,
          distanceUnit: unit,
          reload: reload,
          initialTee: initialTee,
          onStartRound: onStartRound,
        ),
      ),
    );
    return saved;
  }

  testWidgets('zeigt Ladeanzeige, dann die Löcher', (tester) async {
    final completer = Completer<CourseDetails>();
    await pump(tester, () => completer.future);

    expect(find.text('Ich hole die Platzdaten …'), findsOneWidget);

    completer.complete(course());
    await tester.pumpAndSettle();
    expect(find.text('Testplatz'), findsOneWidget);
    expect(find.text('Par 4 · 334 m'), findsWidgets);
    expect(find.textContaining('Bei 2 Löchern fehlen Angaben'), findsOneWidget);
    // Par ist unbekannt, solange Löcher fehlen.
    expect(find.text('–'), findsNWidgets(2));
  });

  testWidgets('Platzdaten neu laden: neuer Stand oder Fehlermeldung', (
    tester,
  ) async {
    final reload = Completer<CourseDetails>();
    var fail = false;
    await pump(
      tester,
      () async => course(),
      reload: () async {
        if (fail) throw const OverpassException('Server ausgelastet.');
        return reload.future;
      },
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Bei 2 Löchern fehlen Angaben'), findsOneWidget);

    final button = find.text('Platzdaten neu laden');
    // Die Liste baut nur, was nahe am sichtbaren Bereich liegt: scrollen,
    // bis der Knopf unten gebaut und sichtbar ist.
    await tester.scrollUntilVisible(button, 300);
    await tester.tap(button);
    await tester.pump();
    expect(find.text('Lädt …'), findsOneWidget);

    // OSM hat jetzt alle Löcher mit Par.
    final complete = course();
    reload.complete(
      complete.withLayout(
        0,
        complete.layouts.single
            .withHole(const CourseHole(number: 2, par: 3))
            .withHole(const CourseHole(number: 3, par: 5)),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Platzdaten aktualisiert.'), findsOneWidget);
    expect(find.textContaining('Bei 2 Löchern fehlen Angaben'), findsNothing);

    fail = true;
    await tester.tap(button);
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Server ausgelastet. Die gespeicherten Daten bleiben.'),
      findsOneWidget,
    );
    expect(find.text('Platzdaten neu laden'), findsOneWidget);
  });

  testWidgets('Yards-Einstellung gilt auch hier', (tester) async {
    await pump(tester, () async => course(), unit: DistanceUnit.yards);
    await tester.pumpAndSettle();
    expect(find.text('Par 4 · 365 yd'), findsWidgets);
  });

  testWidgets('Fehler: Meldung und nochmals versuchen', (tester) async {
    var calls = 0;
    await pump(tester, () async {
      calls++;
      if (calls == 1) throw const OverpassException('Server ausgelastet.');
      return course();
    });
    await tester.pumpAndSettle();

    expect(find.text('Server ausgelastet.'), findsOneWidget);
    await tester.tap(find.text('Nochmals versuchen'));
    await tester.pumpAndSettle();
    expect(find.text('Testplatz'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('fehlende Löcher ergänzen und speichern', (tester) async {
    final saved = await pump(tester, () async => course());
    await tester.pumpAndSettle();

    // Loch 2 fehlt ganz: Par 3 und Länge eintragen.
    // ensureVisible scrollt, bis die Zeile sichtbar ist (Testbildschirm
    // ist nur 800×600 gross).
    await tester.ensureVisible(find.text('Angaben fehlen').first);
    await tester.pump();
    await tester.tap(find.text('Angaben fehlen').first);
    await tester.pumpAndSettle();
    expect(find.text('Loch 2'), findsOneWidget);
    await tester.tap(inSheet('3'));
    await tester.enterText(find.byType(TextField), '150');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    // Loch 3 hat eine Spiellinie, dort wird keine Länge abgefragt.
    await tester.ensureVisible(find.text('Angaben fehlen'));
    await tester.pump();
    await tester.tap(find.text('Angaben fehlen'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(inSheet('5'));
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Angaben fehlen'), findsNothing);
    expect(find.textContaining('fehlen Angaben'), findsNothing);
    expect(find.text('Par 3 · 150 m'), findsOneWidget);
    // Nach oben scrollen (negativ), bis die Zeile wieder gebaut ist.
    await tester.scrollUntilVisible(find.text('Par'), -300);
    expect(find.text('36'), findsOneWidget); // 4·7 + 3 + 5

    final layout = saved.last.layouts.single;
    expect(layout.isComplete, isTrue);
    expect(layout.hole(2)!.lengthMeters, 150);
    expect(layout.hole(3)!.par, 5);
  });

  // Tippfehler wie 99999 würden Platzlänge und Statistik verfälschen.
  testWidgets('Länge: nur 1–1000 m, in Yards umgerechnet', (tester) async {
    final saved = await pump(
      tester,
      () async => course(),
      unit: DistanceUnit.yards,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Angaben fehlen').first);
    await tester.pump();
    await tester.tap(find.text('Angaben fehlen').first);
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Speichern');
    bool canSave() => tester.widget<FilledButton>(save).onPressed != null;

    await tester.enterText(find.byType(TextField), '99999');
    await tester.pump();
    // Höchstens 4 Ziffern, und 9999 yd ist immer noch zu lang.
    expect(find.text('9999'), findsOneWidget);
    expect(find.text('Zwischen 1 und 1094 yd'), findsOneWidget);
    expect(canSave(), isFalse);

    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();
    expect(canSave(), isFalse);

    await tester.enterText(find.byType(TextField), '1094');
    await tester.pump();
    expect(find.text('Zwischen 1 und 1094 yd'), findsNothing);
    expect(canSave(), isTrue);

    // Leer ist erlaubt: Die Länge ist freiwillig.
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(canSave(), isTrue);

    await tester.enterText(find.byType(TextField), '164');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved.last.layouts.single.hole(2)!.lengthMeters, 150);
  });

  testWidgets('eigenen 6-Loch-Platz anlegen und wieder löschen', (
    tester,
  ) async {
    final saved = await pump(tester, () async => course());
    await tester.pumpAndSettle();

    final add = find.text('Eigenen Platz hinzufügen');
    await tester.scrollUntilVisible(add, 300);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Eigener Platz'), findsOneWidget);
    expect(inSheet('6'), findsOneWidget); // Vorschlag
    await tester.tap(find.text('Platz anlegen'));
    await tester.pumpAndSettle();

    // Gespeichert und gleich angezeigt: 6 Löcher, alle zu ergänzen.
    final own = saved.last.layouts.last;
    expect((own.name, own.own, own.expectedHoles), ('6 Loch', true, 6));
    await tester.scrollUntilVisible(find.text('Löcher'), -300);
    expect(find.text('6 Loch'), findsOneWidget); // im Umschalter
    expect(find.textContaining('Bei 6 Löchern fehlen Angaben'), findsOneWidget);

    // Nochmals "6 Loch": Den Namen gibt es schon.
    await tester.scrollUntilVisible(add, 300);
    await tester.tap(add);
    await tester.pumpAndSettle();
    // Das Feld ist leer: Die Meldung nennt den Namen, der gelten würde.
    expect(
      find.text('„6 Loch“ gibt es schon. Gib einen eigenen Namen ein.'),
      findsOneWidget,
    );
    final create = find.widgetWithText(FilledButton, 'Platz anlegen');
    expect(tester.widget<FilledButton>(create).onPressed, isNull);
    await tester.tap(find.bySemanticsLabel('Ein Loch weniger'));
    await tester.pump();
    expect(find.textContaining('gibt es schon'), findsNothing); // 5 Loch
    await tester.enterText(find.byType(TextField), '6 Loch');
    await tester.pump();
    expect(find.text('„6 Loch“ gibt es schon.'), findsOneWidget);
    Navigator.of(tester.element(create)).pop();
    await tester.pumpAndSettle();

    // Löschen mit Rückfrage.
    final delete = find.text('„6 Loch“ löschen');
    await tester.scrollUntilVisible(delete, 300);
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('„6 Loch“ löschen?'), findsOneWidget);
    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();
    expect(saved.last.layouts, hasLength(1));
    expect(find.text('„6 Loch“ löschen'), findsNothing);
  });

  testWidgets('eigenes Loch: Abschlag und Grün auf der Karte setzen', (
    tester,
  ) async {
    final saved = await pump(
      tester,
      () async => course().withAddedLayout(
        const CourseLayout.own(name: '1 Loch', holeCount: 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Loch'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Angaben fehlen'), 300);
    await tester.tap(find.text('Angaben fehlen'));
    await tester.pumpAndSettle();
    await tester.tap(inSheet('3'));
    await tester.tap(find.text('Abschlag und Grün auf der Karte setzen'));
    await tester.pumpAndSettle();
    // Das Par ist schon gespeichert, auch wenn man den Editor abbricht.
    expect(saved.last.layouts.last.hole(1)!.par, 3);

    expect(find.text('Loch 1 setzen'), findsOneWidget);
    expect(find.text('Tippe auf den Abschlag.'), findsOneWidget);
    final done = find.widgetWithText(FilledButton, 'Übernehmen');
    expect(tester.widget<FilledButton>(done).onPressed, isNull);

    final map = tester.getRect(
      find.bySemanticsLabel('Karte zum Setzen von Loch 1'),
    );
    await tester.tapAt(map.center + Offset(0, map.height / 10)); // Abschlag
    await tester.pump();
    expect(find.text('Jetzt auf das Grün tippen.'), findsOneWidget);
    await tester.tapAt(map.center - Offset(0, map.height / 10)); // Grün
    await tester.pump();
    expect(find.textContaining('Länge'), findsOneWidget);
    await tester.tap(done);
    await tester.pumpAndSettle();

    // Zurück auf der Platz-Seite: Spiellinie gespeichert, Länge daraus.
    final hole = saved.last.layouts.last.hole(1)!;
    expect(hole.hasLine, isTrue);
    expect(hole.line.last.lat, greaterThan(hole.line.first.lat)); // oben = N
    expect(saved.last.layouts.last.isComplete, isTrue);
    expect(find.text('Par 3 · ${hole.lengthMeters} m'), findsOneWidget);
  });

  // Zweimal auf denselben Punkt getippt: ein Loch mit 0 m ergäbe auf der
  // Runde "0 m bis Grün" und verfälschte Längen.
  testWidgets('Platz-Editor: Abschlag und Grün nicht am selben Punkt', (
    tester,
  ) async {
    await pump(
      tester,
      () async => course().withAddedLayout(
        const CourseLayout.own(name: '1 Loch', holeCount: 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Loch'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Angaben fehlen'), 300);
    await tester.tap(find.text('Angaben fehlen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abschlag und Grün auf der Karte setzen'));
    await tester.pumpAndSettle();

    final done = find.widgetWithText(FilledButton, 'Übernehmen');
    final map = tester.getRect(
      find.bySemanticsLabel('Karte zum Setzen von Loch 1'),
    );
    await tester.tapAt(map.center);
    await tester.pump();
    await tester.tapAt(map.center);
    await tester.pump();
    expect(
      find.text('Abschlag und Grün liegen zu nahe beieinander.'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(done).onPressed, isNull);

    // Grün weiter weg: wieder in Ordnung.
    await tester.tapAt(map.center - Offset(0, map.height / 10));
    await tester.pump();
    expect(find.textContaining('Länge'), findsOneWidget);
    expect(tester.widget<FilledButton>(done).onPressed, isNotNull);
  });

  group('Abschläge', () {
    /// Vollständiger Platz (alle Löcher mit Par), Loch 1 ca. 334 m.
    CourseDetails complete({List<CourseTee> tees = const []}) {
      final c = course();
      final layout = c.layouts.single
          .withHole(
            const CourseHole(
              number: 2,
              par: 3,
              line: [GeoPoint(47, 7.5), GeoPoint(47.001, 7.5)],
            ),
          )
          .withHole(
            const CourseHole(
              number: 3,
              par: 5,
              line: [GeoPoint(47, 7.5), GeoPoint(47.003, 7.5)],
            ),
          )
          .withTees(tees);
      return c.withLayout(0, layout);
    }

    Future<void> enterName(WidgetTester tester, String name) async {
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        name,
      );
      await tester.pump();
    }

    Finder dialogButton(String label) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, label),
    );

    testWidgets('anlegen: frei benannt, gleich gewählt und gespeichert', (
      tester,
    ) async {
      final saved = await pump(tester, () async => complete());
      await tester.pumpAndSettle();
      expect(find.text('LÖCHER'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Abschlag hinzufügen'));
      await tester.pumpAndSettle();
      expect(find.text('Neuer Abschlag'), findsOneWidget);
      // Leer geht nicht.
      expect(
        tester.widget<TextButton>(dialogButton('Speichern')).onPressed,
        isNull,
      );
      await enterName(tester, ' 58 ');
      await tester.tap(dialogButton('Speichern'));
      await tester.pumpAndSettle();

      expect(find.text('58'), findsOneWidget);
      expect(find.text('LÖCHER · AB 58'), findsOneWidget);
      expect(saved.last.layouts.single.tees.single.name, '58');

      // Ein zweiter mit gleichem Namen (anders geschrieben) geht nicht.
      await tester.tap(find.bySemanticsLabel('Abschlag hinzufügen'));
      await tester.pumpAndSettle();
      await enterName(tester, '58');
      expect(find.text('„58“ gibt es schon.'), findsOneWidget);
      expect(
        tester.widget<TextButton>(dialogButton('Speichern')).onPressed,
        isNull,
      );
      // Mit Farbe.
      await enterName(tester, 'Gelb');
      await tester.tap(find.bySemanticsLabel('Gelb'));
      await tester.pump();
      await tester.tap(dialogButton('Speichern'));
      await tester.pumpAndSettle();
      final tees = saved.last.layouts.single.tees;
      expect([for (final t in tees) t.name], ['58', 'Gelb']);
      expect(tees.last.color, TeeColor.yellow);
      expect(find.text('LÖCHER · AB GELB'), findsOneWidget);

      // Nochmals tippen hebt die Wahl auf.
      await tester.tap(find.text('Gelb'));
      await tester.pump();
      expect(find.text('LÖCHER'), findsOneWidget);
    });

    testWidgets('Länge pro Abschlag: Liste, Gesamtlänge, Loch bleibt', (
      tester,
    ) async {
      final saved = await pump(
        tester,
        () async => complete(tees: [const CourseTee(name: '58')]),
        initialTee: '58',
      );
      await tester.pumpAndSettle();
      expect(find.text('LÖCHER · AB 58'), findsOneWidget);
      expect(find.text('Par 4 · 334 m'), findsWidgets);

      await tester.tap(find.text('1').first); // Loch 1
      await tester.pumpAndSettle();
      expect(find.text('LÄNGE AB 58 (FREIWILLIG)'), findsOneWidget);
      // Vorschlag im leeren Feld: die Länge des Lochs.
      expect(find.widgetWithText(TextField, '334'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '321');
      await tester.pump();
      await tester.tap(inSheet('Speichern'));
      await tester.pumpAndSettle();

      expect(find.text('Par 4 · 321 m'), findsOneWidget);
      final layout = saved.last.layouts.single;
      expect(layout.tee('58')!.lengths, {1: 321});
      // Das Loch selbst behält seine Länge.
      expect(layout.hole(1)!.lengthMeters, 334);

      // Ohne Abschlag wieder die Länge des Lochs.
      await tester.tap(find.text('58'));
      await tester.pump();
      expect(find.text('Par 4 · 321 m'), findsNothing);
    });

    testWidgets('bearbeiten: umbenennen, löschen mit Rückfrage', (
      tester,
    ) async {
      final saved = await pump(
        tester,
        () async => complete(
          tees: [
            const CourseTee(name: '58', lengths: {1: 321}),
            const CourseTee(name: '54'),
          ],
        ),
        initialTee: '58',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('„58“ bearbeiten'));
      await tester.pumpAndSettle();
      expect(find.text('Abschlag bearbeiten'), findsOneWidget);
      // Der eigene Name ist erlaubt, ein anderer vergebener nicht.
      await enterName(tester, '54');
      expect(find.text('„54“ gibt es schon.'), findsOneWidget);
      await enterName(tester, '60');
      await tester.tap(dialogButton('Speichern'));
      await tester.pumpAndSettle();
      expect(find.text('LÖCHER · AB 60'), findsOneWidget);
      var tees = saved.last.layouts.single.tees;
      expect([for (final t in tees) t.name], ['60', '54']);
      expect(tees.first.lengths, {1: 321});

      // Löschen: Längen gehen verloren, deshalb nachfragen.
      await tester.tap(find.text('„60“ bearbeiten'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Löschen'));
      await tester.pumpAndSettle();
      expect(find.text('„60“ löschen?'), findsOneWidget);
      await tester.tap(dialogButton('Löschen'));
      await tester.pumpAndSettle();
      tees = saved.last.layouts.single.tees;
      expect([for (final t in tees) t.name], ['54']);
      expect(find.text('LÖCHER'), findsOneWidget);
    });

    testWidgets('Lage von Hand setzen: Länge kommt daraus', (tester) async {
      final saved = await pump(
        tester,
        () async => complete(tees: [const CourseTee(name: '58')]),
        initialTee: '58',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1').first); // Loch 1
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abschlag 58 auf der Karte setzen'));
      await tester.pumpAndSettle();

      expect(find.text('Loch 1 · 58'), findsOneWidget);
      expect(find.text('Tippe auf den Abschlag „58“.'), findsOneWidget);
      final done = find.widgetWithText(FilledButton, 'Übernehmen');
      expect(tester.widget<FilledButton>(done).onPressed, isNull);

      // Etwas unterhalb der Mitte: im südlichen Teil des Lochs (Norden
      // oben), also vor dem Abschlag aus OSM.
      final map = tester.getRect(
        find.bySemanticsLabel('Karte zum Setzen von Loch 1'),
      );
      await tester.tapAt(map.center + Offset(0, map.height / 8));
      await tester.pump();
      expect(find.textContaining('Länge ab 58:'), findsOneWidget);
      await tester.tap(done);
      await tester.pumpAndSettle();

      final layout = saved.last.layouts.single;
      final at = layout.tee('58')!.positions[1]!;
      expect(at.lat, greaterThan(47));
      expect(at.lat, lessThan(47.0015));
      final length = layout.lengthFor(1, layout.tee('58'));
      expect(length, lessThan(334));
      expect(find.text('Par 4 · $length m'), findsOneWidget);
      // Das Loch selbst bleibt, wie OSM es kennt.
      expect(layout.hole(1)!.lengthMeters, 334);

      // Nochmals öffnen: jetzt „ändern“.
      await tester.tap(find.text('1').first);
      await tester.pumpAndSettle();
      expect(find.text('Abschlag 58 auf der Karte ändern'), findsOneWidget);
    });

    testWidgets('eigenes Loch mit Abschlag: gesetzter Abschlag ist seiner', (
      tester,
    ) async {
      final saved = await pump(
        tester,
        () async => course().withAddedLayout(
          const CourseLayout.own(name: '1 Loch', holeCount: 1).withTees([
            const CourseTee(name: 'Gelb'),
            const CourseTee(name: 'Rot'),
          ]),
        ),
        initialTee: 'Gelb',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 Loch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Angaben fehlen'));
      await tester.pumpAndSettle();
      // Ohne Spiellinie: zuerst Abschlag und Grün, Länge fürs Loch.
      expect(find.text('LÄNGE (FREIWILLIG)'), findsOneWidget);
      await tester.tap(find.text('Abschlag und Grün auf der Karte setzen'));
      await tester.pumpAndSettle();
      final map = tester.getRect(
        find.bySemanticsLabel('Karte zum Setzen von Loch 1'),
      );
      await tester.tapAt(map.center + Offset(0, map.height / 10));
      await tester.pump();
      await tester.tapAt(map.center - Offset(0, map.height / 10));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Übernehmen'));
      await tester.pumpAndSettle();

      final layout = saved.last.layouts.last;
      expect(layout.tee('Gelb')!.positions[1], layout.hole(1)!.tee);

      // Anderer Abschlag gewählt: Das Loch lässt sich trotzdem ändern,
      // und wer nur das Grün verschiebt, setzt nicht diesen Abschlag.
      await tester.tap(find.text('Rot'));
      await tester.pump();
      await tester.tap(find.textContaining('Par 4'));
      await tester.pumpAndSettle();
      expect(find.text('Abschlag Rot auf der Karte setzen'), findsOneWidget);
      await tester.tap(find.text('Loch auf der Karte ändern'));
      await tester.pumpAndSettle();
      await tester.tapAt(map.center - Offset(map.width / 10, map.height / 10));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Übernehmen'));
      await tester.pumpAndSettle();

      final moved = saved.last.layouts.last;
      expect(moved.hole(1)!.green, isNot(layout.hole(1)!.green));
      expect(moved.hole(1)!.tee, layout.hole(1)!.tee);
      expect(moved.tee('Rot')!.positions, isEmpty);
      expect(moved.tee('Gelb')!.positions[1], layout.hole(1)!.tee);
    });

    testWidgets('Runde startet mit dem gewählten Abschlag', (tester) async {
      CourseTee? started;
      var calls = 0;
      await pump(
        tester,
        () async => complete(tees: [const CourseTee(name: '58')]),
        initialTee: '58',
        onStartRound: (_, _, _, tee) {
          calls++;
          started = tee;
        },
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Runde hier starten'));
      expect((calls, started?.name), (1, '58'));

      // Ohne Wahl: kein Abschlag.
      await tester.tap(find.text('58'));
      await tester.pump();
      await tester.tap(find.text('Runde hier starten'));
      expect((calls, started), (2, null));
    });

    testWidgets('unbekannter Abschlag der letzten Runde: keiner gewählt', (
      tester,
    ) async {
      await pump(tester, () async => complete(), initialTee: 'Rot');
      await tester.pumpAndSettle();
      expect(find.text('LÖCHER'), findsOneWidget);
    });
  });
}
