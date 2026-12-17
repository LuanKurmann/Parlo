import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/course_tee.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/green.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/screens/round_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  // Baut den Bildschirm in einer Test-App auf. `finished` merkt sich die
  // Runde, die beim Beenden zurückkommt.
  /// Blatt auf- oder zuklappen lassen. Pfiff bewegt sich dauernd, deshalb
  /// geht pumpAndSettle nicht: erstes Bild startet die Animation, das
  /// zweite liegt nach ihrem Ende.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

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
    // Demo-Platz ohne OSM-Daten: kein Umschalter zur Karte.
    expect(find.text('Karte'), findsNothing);
    expect(find.text('Par 4 · 342 m'), findsOneWidget);
    expect(find.text('Par'), findsOneWidget); // Score-Name
    expect(find.text('Fairway'), findsOneWidget);
  });

  testWidgets('nennt den gewählten Abschlag beim Loch', (tester) async {
    final demo = DemoCourse.newRound();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RoundScreen(
          round: Round(
            courseName: demo.courseName,
            date: demo.date,
            holes: demo.holes,
            tee: '58',
          ),
          onFinish: (_) {},
          onPause: (_, _) {},
          onChanged: (_, _) {},
        ),
      ),
    );
    expect(find.text('Par 4 · 342 m · ab 58'), findsOneWidget);
  });

  testWidgets('+ erhöht die Schläge', (tester) async {
    await pumpRound(tester);

    await tester.tap(find.bySemanticsLabel('Schlag mehr'));
    await tester.pump(); // neu zeichnen nach setState

    expect(find.text('5'), findsOneWidget);
    expect(find.text('Bogey'), findsOneWidget);
  });

  testWidgets('Strafschlag: Art wählen, Schläge steigen mit', (tester) async {
    await pumpRound(tester);

    // "+" öffnet das Blatt.
    await tester.tap(find.bySemanticsLabel('Strafschläge mehr'));
    await settle(tester);
    expect(find.text('Passiert den Besten. Was war es?'), findsOneWidget);

    await tester.tap(find.text('Regelverstoss'));
    await settle(tester);
    expect(find.text('Regelverstoss'), findsNothing); // Blatt zu
    expect(find.text('6'), findsOneWidget); // 4 + 2 Strafschläge

    await tester.tap(find.bySemanticsLabel('Strafschläge mehr'));
    await settle(tester);
    await tester.tap(find.text('Wasser'));
    await settle(tester);
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('Strafschlag im Blatt entfernen', (tester) async {
    await pumpRound(tester);
    await tester.tap(find.bySemanticsLabel('Strafschläge mehr'));
    await settle(tester);
    await tester.tap(find.text('Aus'));
    await settle(tester);
    expect(find.text('5'), findsOneWidget);

    // Wieder öffnen: "Auf diesem Loch" listet die Strafe.
    await tester.tap(find.bySemanticsLabel('Strafschläge mehr'));
    await settle(tester);
    expect(find.text('Auf diesem Loch:'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Aus entfernen'));
    await tester.pump();
    expect(find.text('Auf diesem Loch:'), findsNothing);

    // Schliessen ohne Auswahl: keine neue Strafe.
    await tester.tap(find.byTooltip('Schliessen'));
    await settle(tester);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Passiert den Besten. Was war es?'), findsNothing);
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

    // Par 4: 2 Schläge sind ein Eagle, 1 Schlag ist ein Hole-in-one
    // (kein "Eagle!", obwohl es 3 unter Par ist).
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.bySemanticsLabel('Schlag weniger'));
    }
    await tester.pump();
    expect(find.text('Eagle! Ich flipp aus!'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Schlag weniger'));
    await tester.pump();
    expect(find.text('Hole-in-one! Unglaublich!'), findsOneWidget);
  });

  group('Distanz zum Grün', () {
    // Grün von Loch 1: Mitte bei 47.0001 / 7.5, ca. 22 m gross.
    const green = Green(
      center: GeoPoint(47.0001, 7.5),
      outline: [
        GeoPoint(47.0000, 7.49985),
        GeoPoint(47.0000, 7.50015),
        GeoPoint(47.0002, 7.50015),
        GeoPoint(47.0002, 7.49985),
      ],
    );

    Future<void> pumpWithGps(
      WidgetTester tester,
      Stream<GeoPoint>? positions, {
      DistanceUnit unit = DistanceUnit.meters,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RoundScreen(
          round: DemoCourse.newRound(),
          onFinish: (_) {},
          onPause: (_, _) {},
          onChanged: (_, _) {},
          greens: const {1: green},
          positions: positions,
          distanceUnit: unit,
        ),
      ),
    );

    testWidgets('wartet auf GPS, zeigt dann vorne, Mitte, hinten', (
      tester,
    ) async {
      final gps = StreamController<GeoPoint>();
      addTearDown(gps.close);
      await pumpWithGps(tester, gps.stream);
      expect(find.text('Suche GPS …'), findsOneWidget);

      gps.add(const GeoPoint(46.9991, 7.5)); // 111 m vor der Mitte
      await tester.pump();
      expect(find.bySemanticsLabel('Vorne: 101 Meter'), findsOneWidget);
      expect(find.bySemanticsLabel('Mitte: 111 Meter'), findsOneWidget);
      expect(find.bySemanticsLabel('Hinten: 123 Meter'), findsOneWidget);

      // Näher ran: Die Zahlen folgen der Position.
      gps.add(const GeoPoint(46.9996, 7.5));
      await tester.pump();
      expect(find.bySemanticsLabel('Mitte: 56 Meter'), findsOneWidget);
    });

    testWidgets('in Yards', (tester) async {
      final gps = StreamController<GeoPoint>();
      addTearDown(gps.close);
      await pumpWithGps(tester, gps.stream, unit: DistanceUnit.yards);
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Mitte: 121 Yards'),
        findsOneWidget,
      ); // 111 m
    });

    testWidgets('auf dem Grün: kein vorne/hinten', (tester) async {
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      await pumpWithGps(tester, gps.stream);
      gps.add(const GeoPoint(47.00015, 7.5001)); // im Umriss
      await tester.pump();
      expect(find.text('Auf dem Grün'), findsOneWidget);
      expect(find.text('Vorne'), findsNothing);

      // Wieder runter vom Grün: Zahlen zurück.
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      expect(find.text('Auf dem Grün'), findsNothing);
      expect(find.bySemanticsLabel('Mitte: 111 Meter'), findsOneWidget);
    });

    testWidgets('weit weg und ohne Erlaubnis', (tester) async {
      final gps = StreamController<GeoPoint>();
      addTearDown(gps.close);
      await pumpWithGps(tester, gps.stream);
      gps.add(const GeoPoint(46.95, 7.45)); // Bern
      await tester.pump();
      expect(find.text('Zu weit weg vom Grün'), findsOneWidget);

      await pumpWithGps(tester, null);
      expect(find.text('Standort nicht freigegeben'), findsOneWidget);
    });

    testWidgets('Loch ohne Grün-Daten: keine Karte', (tester) async {
      await pumpWithGps(tester, const Stream.empty());
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pump();
      expect(find.text('Suche GPS …'), findsNothing);
      expect(find.textContaining('Mitte'), findsNothing);
    });

    testWidgets('Bildschirm schliessen kündigt das GPS-Abo', (tester) async {
      var listening = false;
      final gps = StreamController<GeoPoint>(
        onListen: () => listening = true,
        onCancel: () => listening = false,
      );
      await pumpWithGps(tester, gps.stream);
      expect(listening, isTrue);

      await tester.pumpWidget(const SizedBox());
      expect(listening, isFalse);
      // Nicht auf close() warten: Ohne Zuhörer käme das Ende nie an, und
      // der Test würde ewig hängen.
      unawaited(gps.close());
    });
  });

  // Grosse Schrift (iPhone-Einstellungen): nichts darf überlaufen.
  for (final scale in const [1.3, 1.6, 2.0]) {
    testWidgets('Scorecard mit Schrift ×$scale', (tester) async {
      // Breit: Die Test-Schrift ist breiter als die echte (CLAUDE.md).
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (_, _) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('Schläge auf der Karte', () {
    // Loch 1 des Demo-Platzes (Par 4) mit einer Linie nach Norden aufs
    // Grün von oben.
    const green = Green(
      center: GeoPoint(47.0001, 7.5),
      outline: [
        GeoPoint(47.0000, 7.49985),
        GeoPoint(47.0000, 7.50015),
        GeoPoint(47.0002, 7.50015),
        GeoPoint(47.0002, 7.49985),
      ],
    );
    const tee = GeoPoint(46.9973, 7.5); // ≈ 311 m vor der Mitte
    const hole = CourseHole(number: 1, line: [tee, GeoPoint(47.0001, 7.5)]);
    const course = CourseDetails(
      name: 'Testplatz',
      layouts: [
        CourseLayout(name: '9 Loch', holes: [hole], boundary: []),
      ],
      features: [],
    );

    /// Bildschirmgrösse eines Handys (logische Pixel) statt 800×600.
    void phone(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    for (final (name, size) in const [
      ('iPhone SE', Size(375, 667)),
      ('iPhone 16', Size(393, 852)),
    ]) {
      testWidgets('Kartenansicht passt auf $name', (tester) async {
        phone(tester, size);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RoundScreen(
              round: DemoCourse.newRound(),
              onFinish: (_) {},
              onPause: (_, _) {},
              onChanged: (_, _) {},
              greens: const {1: green},
              positions: const Stream.empty(),
              course: course,
              layout: course.layouts.first,
              startWithMap: true,
            ),
          ),
        );
        // Überlauf würde als Fehler gemeldet; die Karte muss sichtbar sein.
        expect(tester.takeException(), isNull);
        final map = tester.getSize(find.bySemanticsLabel('Karte von Loch 1'));
        expect(map.height, greaterThan(120));
      });
    }

    // Grosse Schrift (iPhone-Einstellungen): nichts darf überlaufen.
    // Flutter meldet einen Überlauf als Fehler, takeException fängt ihn.
    for (final scale in const [1.3, 1.6, 2.0]) {
      testWidgets('Kartenansicht mit Schrift ×$scale', (tester) async {
        // Breit: Die Test-Schrift ist breiter als die echte (CLAUDE.md).
        phone(tester, const Size(800, 1000));
        final start = DemoCourse.newRound();
        final round = start.updateHole(
          0,
          start.holes[0].addShot(
            const Shot(
              from: tee,
              to: GeoPoint(46.9991, 7.5),
              club: Club.driver,
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: RoundScreen(
              round: round,
              onFinish: (_) {},
              onPause: (_, _) {},
              onChanged: (_, _) {},
              greens: const {1: green},
              positions: Stream.value(const GeoPoint(46.9991, 7.5)),
              course: course,
              layout: course.layouts.first,
              startWithMap: true,
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        // Die Karte bleibt brauchbar gross.
        final map = tester.getSize(find.bySemanticsLabel('Karte von Loch 1'));
        expect(map.height, greaterThan(120));
      });
    }

    // Die Quellenangabe ist Pflicht (ODbL, swisstopo). Früher lag
    // "Rückgängig" genau darüber.
    testWidgets('Rückgängig und Verlauf verdecken die Quelle nicht', (
      tester,
    ) async {
      // Breit: Die Test-Schrift ist breiter als die echte (CLAUDE.md).
      phone(tester, const Size(800, 1000));
      final start = DemoCourse.newRound();
      final round = start.updateHole(
        0,
        start.holes[0].addShot(
          const Shot(from: tee, to: GeoPoint(46.9991, 7.5), club: Club.driver),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: round,
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (_, _) {},
            greens: const {1: green},
            positions: const Stream.empty(),
            course: course,
            layout: course.layouts.first,
            startWithMap: true,
          ),
        ),
      );
      final source = tester.getRect(find.text('© OpenStreetMap'));
      for (final pill in ['↶ Rückgängig', 'Verlauf · 1']) {
        final rect = tester.getRect(find.text(pill));
        expect(rect.overlaps(source), isFalse, reason: pill);
      }
      // Die Knöpfe funktionieren weiterhin.
      await tester.tap(find.text('↶ Rückgängig'));
      await tester.pump();
      expect(find.text('↶ Rückgängig'), findsNothing);
    });

    testWidgets('Strafe auf der Karte: droppen, alte Stelle, ohne Drop', (
      tester,
    ) async {
      phone(tester, const Size(393, 852));
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      Round? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (round, _) => saved = round,
            greens: const {1: green},
            positions: gps.stream,
            course: course,
            layout: course.layouts.first,
            startWithMap: true,
          ),
        ),
      );
      Future<void> penalty(String type) async {
        await tester.tap(find.bySemanticsLabel(RegExp('Strafschlag erfassen')));
        await settle(tester);
        await tester.tap(find.text(type));
        await settle(tester);
      }

      // Abschlag ins Aus, ohne den Schlag zu erfassen: Schlag + Strafe,
      // der Ball bleibt auf dem Abschlag.
      gps.add(tee);
      await tester.pump();
      await penalty('Aus');
      expect(find.text('Drop nach Aus'), findsOneWidget);
      expect(find.text('Ball hier (GPS)'), findsNothing);
      expect(find.text('Strafe 1'), findsOneWidget);
      expect(
        find.text('Der Schlag zählt mit, nicht extra erfassen.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Alte Stelle'));
      await tester.pump();
      expect(find.text('2'), findsOneWidget); // nächster Schlag ist der 3.
      expect(
        find.text(
          'Schlag und Strafe gezählt. Nochmals von hier, noch 311 m. '
          'Du schaffst das!',
        ),
        findsOneWidget,
      );
      final out = saved!.holes[0].shots.single;
      expect(
        (out.drop, out.back, out.from, out.to),
        (PenaltyType.outOfBounds, true, tee, tee),
      );

      // Rückgängig: Schlag und Strafe weg.
      await tester.tap(find.bySemanticsLabel('Letzten Schlag rückgängig'));
      await tester.pump();
      expect(find.text('4'), findsOneWidget); // Startwert Par
      expect(find.text('+ Strafe'), findsOneWidget);

      // Abschlag 200 m, dann ins Wasser; Drop neben dem Teich, 67 m vor
      // der Grünmitte (0.0006° Breite).
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      await tester.tap(find.text('Ball hier (GPS)'));
      await tester.pump();
      await penalty('Wasser');
      gps.add(const GeoPoint(46.9995, 7.5));
      await tester.pump();
      expect(find.text('Drop hier: noch 67 m bis zum Grün.'), findsOneWidget);
      await tester.tap(find.text('Hier droppen'));
      await tester.pump();
      expect(find.text('Drop nach Wasser'), findsNothing);
      expect(
        find.text('Schlag und Strafe gezählt. Noch 67 m bis zum Grün.'),
        findsOneWidget,
      );
      expect(find.text('3'), findsOneWidget); // 2 Schläge + 1 Strafe
      expect(find.text('Verlauf · 2'), findsOneWidget);
      final drop = saved!.holes[0].shots.last;
      expect(
        (drop.drop, drop.back, drop.to),
        (PenaltyType.water, false, const GeoPoint(46.9995, 7.5)),
      );

      // Regelverstoss: Der Ball bleibt, wo er ist. Nur +2, kein Drop.
      await penalty('Regelverstoss');
      expect(find.text('Drop nach Regelverstoss'), findsNothing);
      expect(find.text('Ball hier (GPS)'), findsOneWidget);
      expect(find.text('5'), findsOneWidget); // 2 + 1 + 2
      expect(find.text('Strafe 3'), findsOneWidget);
      expect(saved!.holes[0].shots, hasLength(2));

      // Pfiffs Blase ausblenden lassen (sonst läuft am Ende ein Timer).
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Aus und hier droppen: Platzregel E-5, zwei Strafschläge', (
      tester,
    ) async {
      phone(tester, const Size(393, 852));
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      Round? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (round, _) => saved = round,
            greens: const {1: green},
            positions: gps.stream,
            course: course,
            layout: course.layouts.first,
            startWithMap: true,
          ),
        ),
      );
      gps.add(tee);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(RegExp('Strafschlag erfassen')));
      await settle(tester);
      await tester.tap(find.text('Aus'));
      await settle(tester);
      // Der Unterschied steht im Drop-Feld.
      expect(
        find.text('Hier droppen: +2 (Platzregel E-5). Alte Stelle: +1.'),
        findsOneWidget,
      );

      // Drop auf dem Fairway, 200 m weiter.
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      await tester.tap(find.text('Hier droppen'));
      await tester.pump();
      // 1 Schlag ins Aus + 2 Strafschläge, der nächste ist der 4.
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Strafe 2'), findsOneWidget);
      final hole = saved!.holes[0];
      expect(hole.penalties, [PenaltyType.outOfBoundsDrop]);
      expect(hole.shots.single.drop, PenaltyType.outOfBoundsDrop);

      // Rückgängig: alles weg.
      await tester.tap(find.bySemanticsLabel('Letzten Schlag rückgängig'));
      await tester.pump();
      expect(find.text('4'), findsOneWidget);
      expect(saved!.holes[0].penalties, isEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('GPS-Schläge mit Schläger, Rückgängig', (tester) async {
      phone(tester, const Size(393, 852));
      // sync: Positionen kommen sofort an, nicht erst ein Bild später.
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (_, _) {},
            greens: const {1: green},
            positions: gps.stream,
            course: course,
            layout: course.layouts.first,
            startWithMap: true,
          ),
        ),
      );

      // Ohne GPS-Position ist der Knopf ausgegraut.
      final button = find.widgetWithText(FilledButton, 'Ball hier (GPS)');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      // Abschlag mit dem Driver, Ball liegt 200 m weiter.
      await tester.tap(find.text('Schläger · Vorschlag'));
      await tester.pumpAndSettle();
      // Vom Abschlag schlägt die Kachel schon den Driver vor; getippt wird
      // der im Auswahlblatt (der letzte gefundene).
      await tester.tap(find.text('Driver').last);
      await tester.pumpAndSettle();
      expect(find.text('Driver'), findsOneWidget); // in der Kachel
      expect(find.text('Schläger'), findsOneWidget);
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      expect(find.text('1'), findsOneWidget); // Schläge
      // Schläger wieder leer, stattdessen der Vorschlag: noch 111 m zur
      // Grünmitte, Eisen 9 (Standard 115 m) reicht.
      expect(find.text('Schläger · Vorschlag'), findsOneWidget);
      expect(find.text('Eisen 9'), findsOneWidget);
      expect(find.text('Unterwegs'), findsOneWidget);
      // Pfiff kommentiert kurz (Testplatz ohne Fairway: kein Urteil dazu).
      expect(find.text('Wow, 200 m mit dem Driver!'), findsOneWidget);
      // Nach 4 Sekunden ausgeblendet (plus Zeit fürs Ausblenden).
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Wow, 200 m mit dem Driver!'), findsNothing);
      expect(
        find.text('1 Schlag erfasst. Tippe, wo der Ball jetzt liegt.'),
        findsOneWidget,
      );

      // Zweiter Schlag aufs Grün: 2 Schläge + 2 Putts = Par.
      gps.add(const GeoPoint(47.0001, 7.5001));
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Par'), findsOneWidget);

      // Auf dem Grün: Putt-Feld statt Ball-Knopf. Ein Putt weniger = Birdie.
      expect(find.text('Wie viele Putts?'), findsOneWidget);
      expect(button, findsNothing);
      await tester.tap(find.bySemanticsLabel('Putts weniger'));
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Birdie'), findsOneWidget);
      expect(find.text('Birdie! Stark gespielt!'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Putts mehr'));
      await tester.pump();
      expect(find.text('Par'), findsOneWidget);

      // Verlauf zeigt beide Schläge.
      await tester.tap(find.text('Verlauf · 2'));
      await tester.pumpAndSettle();
      expect(find.text('Loch 1 · Par 4'), findsOneWidget);
      expect(find.text('Driver'), findsOneWidget);
      expect(find.textContaining('aufs Grün'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20)); // Blatt schliessen
      await tester.pumpAndSettle();

      // In der Scorecard rechnen die Putts gleich: einer weniger = Birdie.
      // (Die Testschrift ist breiter: Scorecard auf 800×1000.)
      tester.view.physicalSize = const Size(800, 1000);
      await tester.tap(find.text('Scorecard'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Putts weniger'));
      await tester.pump();
      expect(find.text('Birdie'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Putts mehr'));
      await tester.pump();
      expect(find.text('Par'), findsOneWidget);
      await tester.tap(find.text('Karte'));
      tester.view.physicalSize = const Size(393, 852);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Letzten Schlag rückgängig'));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets(
      'Schlag ohne gewählten Schläger: Pfiff gibt einmal einen Tipp',
      (tester) async {
        phone(tester, const Size(393, 852));
        final gps = StreamController<GeoPoint>(sync: true);
        addTearDown(gps.close);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RoundScreen(
              round: DemoCourse.newRound(),
              onFinish: (_) {},
              onPause: (_, _) {},
              onChanged: (_, _) {},
              greens: const {1: green},
              positions: gps.stream,
              course: course,
              layout: course.layouts.first,
              startWithMap: true,
            ),
          ),
        );
        final button = find.widgetWithText(FilledButton, 'Ball hier (GPS)');

        // Erster Schlag nur mit dem Vorschlag: Der zählt nicht für die
        // Schlägerdistanzen, Pfiff sagt das.
        gps.add(const GeoPoint(46.9991, 7.5));
        await tester.pump();
        await tester.tap(button);
        await tester.pump();
        const tip =
            'Wow, 200 m! Tipp: Wähl den Schläger vor dem Schlag, '
            'dann lerne ich deine Distanzen.';
        expect(find.text(tip), findsOneWidget);
        // Länger sichtbar als ein normaler Kommentar (4 s).
        await tester.pump(const Duration(seconds: 5));
        expect(find.text(tip), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(tip), findsNothing);

        // Zweiter Schlag wieder ohne Schläger: kein Tipp mehr.
        gps.add(const GeoPoint(46.9995, 7.5));
        await tester.pump();
        await tester.tap(button);
        await tester.pump();
        expect(find.textContaining('Tipp:'), findsNothing);
        expect(find.text('44 m. Weiter gehts!'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets('bewusst „Ohne Schläger“ gewählt: kein Tipp', (tester) async {
      phone(tester, const Size(393, 852));
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (_, _) {},
            greens: const {1: green},
            positions: gps.stream,
            course: course,
            layout: course.layouts.first,
            startWithMap: true,
          ),
        ),
      );
      await tester.tap(find.text('Schläger · Vorschlag'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ohne'));
      await tester.pumpAndSettle();
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
      await tester.pump();
      expect(find.text('Wow, 200 m!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    group('echter Abschlag', () {
      // Abschlagfläche 22 m vor dem Linienanfang, Mitte 46.9975 / 7.5.
      const front = MapFeature(
        kind: FeatureKind.tee,
        rings: [
          [
            GeoPoint(46.99745, 7.49993),
            GeoPoint(46.99745, 7.50007),
            GeoPoint(46.99755, 7.50007),
            GeoPoint(46.99755, 7.49993),
          ],
        ],
      );
      const withTees = CourseDetails(
        name: 'Testplatz',
        layouts: [
          CourseLayout(name: '9 Loch', holes: [hole], boundary: []),
        ],
        features: [front],
      );

      Future<(List<Round>, List<(int, GeoPoint)>)> pumpTee(
        WidgetTester tester,
        Stream<GeoPoint> gps, {
        CourseTee? tee,
      }) async {
        final changed = <Round>[];
        final learned = <(int, GeoPoint)>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RoundScreen(
              round: DemoCourse.newRound(),
              onFinish: (_) {},
              onPause: (_, _) {},
              onChanged: (r, _) => changed.add(r),
              greens: const {1: green},
              positions: gps,
              course: withTees,
              layout: withTees.layouts.first,
              tee: tee,
              onTeeLearned: (hole, at) => learned.add((hole, at)),
              startWithMap: true,
            ),
          ),
        );
        return (changed, learned);
      }

      testWidgets('auf dem Abschlag gestanden: erster Schlag von dort', (
        tester,
      ) async {
        phone(tester, const Size(393, 852));
        final gps = StreamController<GeoPoint>(sync: true);
        addTearDown(gps.close);
        final (changed, learned) = await pumpTee(
          tester,
          gps.stream,
          tee: const CourseTee(name: '54'),
        );
        // Auf dem Abschlag (etwas neben der Mitte), dann zum Ball laufen.
        gps.add(const GeoPoint(46.99752, 7.50003));
        await tester.pump();
        gps.add(const GeoPoint(46.9985, 7.5));
        gps.add(const GeoPoint(46.9991, 7.5));
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
        await tester.pump();

        final shot = changed.last.holes[0].shots.single;
        // Mitte der Fläche (Kommazahlen: auf 1 cm genau vergleichen).
        const middle = GeoPoint(46.9975, 7.5);
        expect(shot.from.distanceTo(middle), lessThan(0.01));
        final (hole, at) = learned.single;
        expect(hole, 1);
        expect(at, shot.from);
        // Nur beim ersten Schlag.
        gps.add(const GeoPoint(46.9995, 7.5));
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
        await tester.pump();
        expect(learned, hasLength(1));
        await tester.pump(const Duration(seconds: 9));
      });

      testWidgets('ohne Abschlagflächen: wo man 15 s stand', (tester) async {
        phone(tester, const Size(393, 852));
        final gps = StreamController<GeoPoint>(sync: true);
        addTearDown(gps.close);
        var now = DateTime(2026, 12, 16, 10);
        final changed = <Round>[];
        final learned = <(int, GeoPoint)>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RoundScreen(
              round: DemoCourse.newRound(),
              onFinish: (_) {},
              onPause: (_, _) {},
              onChanged: (r, _) => changed.add(r),
              greens: const {1: green},
              positions: gps.stream,
              course: course, // ohne Abschlagflächen
              layout: course.layouts.first,
              tee: const CourseTee(name: 'Rot'),
              onTeeLearned: (hole, at) => learned.add((hole, at)),
              clock: () => now,
              startWithMap: true,
            ),
          ),
        );
        // Über den hinteren Abschlag gehen, ohne anzuhalten …
        gps.add(tee);
        now = now.add(const Duration(seconds: 5));
        gps.add(const GeoPoint(46.9974, 7.5));
        now = now.add(const Duration(seconds: 5));
        // … und 67 m weiter vorne 20 s stehen, dann zum Ball.
        const front = GeoPoint(46.9979, 7.5);
        gps.add(front);
        now = now.add(const Duration(seconds: 20));
        gps.add(const GeoPoint(46.9991, 7.5));
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
        await tester.pump();

        expect(changed.last.holes[0].shots.single.from, front);
        expect(learned, [(1, front)]);
        await tester.pump(const Duration(seconds: 9));
      });

      testWidgets('bekannte Lage des Abschlags: Karte beginnt dort', (
        tester,
      ) async {
        phone(tester, const Size(393, 852));
        final gps = StreamController<GeoPoint>(sync: true);
        addTearDown(gps.close);
        const known = GeoPoint(46.9970, 7.5);
        final (changed, learned) = await pumpTee(
          tester,
          gps.stream,
          tee: const CourseTee(name: '58').withPosition(1, known),
        );
        // GPS erst beim Ball: kein Abschlag erkannt, die Lage gilt.
        gps.add(const GeoPoint(46.9991, 7.5));
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
        await tester.pump();
        expect(changed.last.holes[0].shots.single.from, known);
        expect(learned, isEmpty);
        await tester.pump(const Duration(seconds: 9));
      });
    });

    testWidgets('Ball nicht im Loch: nachfragen beim Verlassen', (
      tester,
    ) async {
      phone(tester, const Size(393, 852));
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      Round? changed;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (round, _) => changed = round,
            greens: const {1: green},
            positions: gps.stream,
            course: course,
            layout: course.layouts.first,
            startWithMap: true,
          ),
        ),
      );
      gps.add(const GeoPoint(46.9991, 7.5));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
      await tester.pump();

      // Abbrechen: bleibt auf Loch 1.
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
      expect(find.text('Ball noch nicht im Loch'), findsOneWidget);
      await tester.tap(find.text('Zurück zum Loch'));
      await tester.pumpAndSettle();
      expect(find.text('Ball noch nicht im Loch'), findsNothing);
      expect(changed?.holes[0].inPlay ?? true, isTrue);

      // Nachtragen: 1 Schlag + 1 aufs Grün + 2 Putts = 4.
      await tester.tap(find.text('Nächstes Loch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Loch mit 4 Schlägen beenden'));
      await tester.pumpAndSettle();
      final hole = changed!.holes[0];
      expect((hole.strokes, hole.putts, hole.holedOut), (4, 2, true));
      expect(find.text('Ball noch nicht im Loch'), findsNothing);
    });

    testWidgets('Abschlag neben dem Fairway setzt Fairway links', (
      tester,
    ) async {
      // Breiter als ein Handy: Die Test-Schrift ist breiter als die echte,
      // sonst läuft die Fairway-Zeile über.
      phone(tester, const Size(800, 1000));
      final gps = StreamController<GeoPoint>(sync: true);
      addTearDown(gps.close);
      Round? saved;
      // Fairway 150–250 m vom Abschlag, ca. 30 m breit um die Linie.
      const withFairway = CourseDetails(
        name: 'Testplatz',
        layouts: [
          CourseLayout(name: '9 Loch', holes: [hole], boundary: []),
        ],
        features: [
          MapFeature(
            kind: FeatureKind.fairway,
            rings: [
              [
                GeoPoint(46.9987, 7.4998),
                GeoPoint(46.9987, 7.5002),
                GeoPoint(46.9996, 7.5002),
                GeoPoint(46.9996, 7.4998),
              ],
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: RoundScreen(
            round: DemoCourse.newRound(),
            onFinish: (_) {},
            onPause: (_, _) {},
            onChanged: (r, _) => saved = r,
            greens: const {1: green},
            positions: gps.stream,
            course: withFairway,
            layout: withFairway.layouts.first,
            startWithMap: true,
          ),
        ),
      );
      expect(DemoCourse.newRound().holes[0].fairway, Fairway.hit);

      gps.add(const GeoPoint(46.9991, 7.4994)); // ca. 30 m links
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
      await tester.pump();
      expect(saved!.holes[0].fairway, Fairway.left);
      await tester.tap(find.text('Scorecard'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Links')),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Getroffen')),
        isSemantics(isSelected: false),
      );
      await tester.tap(find.text('Karte'));
      await tester.pumpAndSettle();

      // Zweiter Schlag ändert das Fairway nicht mehr.
      gps.add(const GeoPoint(46.9993, 7.5)); // auf dem Fairway
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Ball hier (GPS)'));
      await tester.pump();
      expect(saved!.holes[0].fairway, Fairway.left);
    });
  });
}
