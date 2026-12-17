import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/services/aerial_tiles.dart';
import 'package:parlo/widgets/aerial_layer.dart';
import 'package:parlo/theme/app_theme.dart';
import 'package:parlo/widgets/hole_map.dart';

void main() {
  // Gerades Loch nach Norden, 0.0018 Grad ≈ 200 m.
  const tee = GeoPoint(47.0, 7.5);
  const green = GeoPoint(47.0018, 7.5);
  const hole = CourseHole(number: 1, line: [tee, green], par: 3);
  const course = CourseDetails(
    name: 'Testplatz',
    layouts: [
      CourseLayout(name: '9 Loch', holes: [hole], boundary: []),
    ],
    features: [],
  );

  Future<void> pumpMap(
    WidgetTester tester, {
    GeoPoint? position,
    DistanceUnit unit = DistanceUnit.meters,
    List<Shot> shots = const [],
    CourseHole mapHole = hole,
  }) {
    // Das Ziel gehört dem Aufrufer. StatefulBuilder spielt hier den
    // Aufrufer: ein kleiner State mit setState, ohne eigene Klasse.
    GeoPoint? target;
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 460,
              child: StatefulBuilder(
                builder: (context, setState) => HoleMap(
                  course: course,
                  hole: mapHole,
                  position: position,
                  unit: unit,
                  shots: shots,
                  target: target,
                  onTargetChanged: (t) => setState(() => target = t),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder map() => find.bySemanticsLabel('Karte von Loch 1');

  /// Liest die zwei Zahlen aus dem Satz unter der Karte.
  (int, int) distances(WidgetTester tester) {
    final note = find.textContaining('zum Ziel');
    expect(note, findsOneWidget);
    final text = tester.widget<Text>(note).data!;
    final numbers = RegExp(r'\d+').allMatches(text).map((m) => m.group(0)!);
    final [toTarget, toGreen] = numbers.map(int.parse).toList();
    return (toTarget, toGreen);
  }

  testWidgets('ohne Ziel: Hinweis zum Antippen', (tester) async {
    await pumpMap(tester);
    expect(
      find.text('Tippe, wo dein Ball liegt, oder orte ihn per GPS.'),
      findsOneWidget,
    );
  });

  testWidgets('Ziel auf der Linie: beide Teile ergeben die Lochlänge', (
    tester,
  ) async {
    await pumpMap(tester);
    // Die Linie liegt mittig, also ist die Mitte der Karte auf ihr.
    await tester.tapAt(tester.getCenter(map()));
    await tester.pump();

    expect(find.textContaining('Vom Abschlag:'), findsOneWidget);
    final (toTarget, toGreen) = distances(tester);
    expect(toTarget, greaterThan(50));
    expect(toGreen, greaterThan(50));
    expect(toTarget + toGreen, inInclusiveRange(199, 201));
  });

  testWidgets('nochmals aufs Ziel tippen entfernt es', (tester) async {
    await pumpMap(tester);
    final center = tester.getCenter(map());
    await tester.tapAt(center);
    await tester.pump();
    await tester.tapAt(center + const Offset(5, 5));
    await tester.pump();
    expect(find.textContaining('zum Ziel'), findsNothing);
  });

  testWidgets('mit Position: gemessen ab Standort, in Yards', (tester) async {
    // 50 m vor dem Abschlag Richtung Grün.
    await pumpMap(
      tester,
      position: const GeoPoint(47.00045, 7.5),
      unit: DistanceUnit.yards,
    );
    await tester.tapAt(tester.getCenter(map()));
    await tester.pump();

    expect(find.textContaining('Vom Abschlag'), findsNothing);
    expect(find.textContaining(' yd zum Ziel'), findsOneWidget);
    final (toTarget, toGreen) = distances(tester);
    // Rest des Lochs ab Standort: 150 m ≈ 164 yd.
    expect(toTarget + toGreen, inInclusiveRange(163, 165));
  });

  testWidgets('Position weit weg zählt nicht', (tester) async {
    await pumpMap(tester, position: const GeoPoint(46.95, 7.45));
    await tester.tapAt(tester.getCenter(map()));
    await tester.pump();
    expect(find.textContaining('Vom Abschlag:'), findsOneWidget);
  });

  testWidgets('mit Schlägen: Zählung im Hinweis, gemessen ab Ball', (
    tester,
  ) async {
    // Ein Schlag 100 m Richtung Grün (0.0009 Grad).
    await pumpMap(
      tester,
      shots: const [Shot(from: tee, to: GeoPoint(47.0009, 7.5))],
    );
    expect(
      find.text('1 Schlag erfasst. Tippe, wo der Ball jetzt liegt.'),
      findsOneWidget,
    );

    await tester.tapAt(tester.getCenter(map()));
    await tester.pump();
    expect(find.textContaining('Vom Abschlag'), findsNothing);
    final (toTarget, toGreen) = distances(tester);
    expect(toTarget + toGreen, inInclusiveRange(99, 101)); // Rest ab Ball
  });

  /// Wie viele Meter 60 Pixel auf der Karte sind: zwei Ziele übereinander
  /// antippen und die Distanzen zum Grün vergleichen.
  Future<int> metersPer60Pixels(WidgetTester tester) async {
    final c = tester.getCenter(map());
    await tester.tapAt(c);
    await tester.pump();
    final (_, a) = distances(tester);
    await tester.tapAt(c - const Offset(0, 60));
    await tester.pump();
    final (_, b) = distances(tester);
    // Ziel wieder entfernen (nochmals draufgetippt), sonst stört es die
    // nächste Messung.
    await tester.tapAt(c - const Offset(0, 60));
    await tester.pump();
    return a - b;
  }

  /// Zwei Finger auseinanderziehen.
  Future<void> zoomIn(WidgetTester tester) async {
    final c = tester.getCenter(map());
    final a = await tester.startGesture(c - const Offset(20, 0));
    final b = await tester.startGesture(c + const Offset(20, 0), pointer: 2);
    // In kleinen Schritten, beide Finger gleichzeitig wie echte Finger.
    // Flutter erkennt die Geste erst nach etwas Bewegung (Slop); erst ab
    // da zählt der Faktor, deshalb weit auseinander.
    for (var x = 22.0; x <= 140; x += 4) {
      await a.moveTo(c - Offset(x, 0));
      await b.moveTo(c + Offset(x, 0));
    }
    await a.up();
    await b.up();
    await tester.pump();
  }

  testWidgets('nach einem Schlag zeigt die Karte nur den Rest, grösser', (
    tester,
  ) async {
    await pumpMap(tester);
    final whole = await metersPer60Pixels(tester);

    // Ball 100 m weiter: Rest 100 m, gezeigt werden mindestens 150 m.
    await pumpMap(
      tester,
      shots: const [Shot(from: tee, to: GeoPoint(47.0009, 7.5))],
    );
    final rest = await metersPer60Pixels(tester);
    expect(rest, lessThan(whole));
  });

  testWidgets('Fingerzoom vergrössert, "Übersicht" setzt zurück', (
    tester,
  ) async {
    await pumpMap(tester);
    final before = await metersPer60Pixels(tester);
    expect(find.text('Übersicht'), findsNothing);

    await zoomIn(tester);
    expect(find.text('Übersicht'), findsOneWidget);
    final zoomed = await metersPer60Pixels(tester);
    expect(zoomed, lessThan(before ~/ 2)); // gut 2-fach

    await tester.tap(find.text('Übersicht'));
    await tester.pump();
    expect(find.text('Übersicht'), findsNothing);
    expect(await metersPer60Pixels(tester), before);
  });

  testWidgets('Zoom bleibt, wenn GPS sich meldet (gleiches Loch neu gebaut)', (
    tester,
  ) async {
    await pumpMap(tester);
    await zoomIn(tester);
    expect(find.text('Übersicht'), findsOneWidget);

    // Die Runde baut das Loch bei jedem Neuzeichnen neu (ab dem Abschlag):
    // ein anderes Objekt mit demselben Inhalt.
    await pumpMap(
      tester,
      mapHole: hole.startingAt(tee),
      position: const GeoPoint(47.0002, 7.5),
    );
    expect(find.text('Übersicht'), findsOneWidget);
  });

  testWidgets('anderes Loch: Zoom zurückgesetzt', (tester) async {
    await pumpMap(tester);
    await zoomIn(tester);
    await pumpMap(
      tester,
      mapHole: const CourseHole(
        number: 2,
        line: [tee, GeoPoint(47.0013, 7.5)],
        par: 3,
      ),
    );
    expect(find.text('Übersicht'), findsNothing);
  });

  test('Loch: gleich bei gleichem Inhalt', () {
    expect(hole.startingAt(tee), hole);
    expect(hole.startingAt(tee).hashCode, hole.hashCode);
    expect(hole.withPar(4), isNot(hole));
  });

  test('Rest des Lochs ab dem Ball', () {
    const corner = GeoPoint(47.001, 7.501);
    const dogleg = CourseHole(number: 2, line: [tee, corner, green]);
    // Vor dem Knick: Knick gehört noch dazu.
    const early = GeoPoint(47.0003, 7.5003);
    expect(remainingLine(dogleg, early), [early, corner, green]);
    // Nach dem Knick: nur noch das Grün.
    const late = GeoPoint(47.0014, 7.5008);
    expect(remainingLine(dogleg, late), [late, green]);
    // Auf dem Grün: nicht leer.
    expect(remainingLine(dogleg, green), [green, green]);
  });

  group('Luftbild', () {
    Future<List<bool>> pumpAerial(
      WidgetTester tester,
      _RecordingSource source, {
      required bool aerial,
    }) async {
      final changes = <bool>[];
      final tiles = AerialTiles(source);
      addTearDown(tiles.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 460,
                child: HoleMap(
                  course: course,
                  hole: hole,
                  onTargetChanged: (_) {},
                  aerialTiles: tiles,
                  aerial: aerial,
                  onAerialChanged: changes.add,
                ),
              ),
            ),
          ),
        ),
      );
      return changes;
    }

    testWidgets('Knopf schaltet um, gezeichnete Karte lädt nichts', (
      tester,
    ) async {
      final source = _RecordingSource();
      final changes = await pumpAerial(tester, source, aerial: false);
      expect(find.bySemanticsLabel('Karte von Loch 1'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Karte: OpenStreetMap-Mitwirkende'),
        findsOneWidget,
      );
      expect(source.requests, isEmpty);
      expect(_featuresLayer, findsNothing); // zeichnet die Karte selbst

      await tester.tap(find.bySemanticsLabel('Luftbild zeigen'));
      expect(changes, [true]);
    });

    testWidgets('Luftbild: Quellenangabe und Kacheln rund ums Loch', (
      tester,
    ) async {
      final source = _RecordingSource();
      final changes = await pumpAerial(tester, source, aerial: true);
      expect(
        find.bySemanticsLabel(
          'Luftbild: swisstopo. Karte: OpenStreetMap-Mitwirkende',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Karte von Loch 1'), findsOneWidget);
      // Unter dem Luftbild liegt die gezeichnete Karte: Wo eine Kachel
      // fehlt (kein Empfang), sieht man sie statt einer leeren Fläche.
      expect(_featuresLayer, findsOneWidget);

      // Kacheln in hoher Auflösung, alle in der Nähe des Lochs.
      expect(source.requests, isNotEmpty);
      for (final key in source.requests) {
        expect(key.z, greaterThanOrEqualTo(17));
        final corner = TileKey.corner(key.z, key.x, key.y);
        expect(corner.distanceTo(tee), lessThan(600));
      }

      await tester.tap(find.bySemanticsLabel('Gezeichnete Karte zeigen'));
      expect(changes, [false]);
    });
  });
}

/// Die Ebene mit den gezeichneten Flächen unter dem Luftbild.
final _featuresLayer = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is FeaturesPainter,
);

/// Merkt sich die angefragten Kacheln, liefert aber keine (wie offline).
class _RecordingSource implements TileSource {
  final requests = <TileKey>[];

  @override
  Future<Uint8List?> fetch(TileKey key) async {
    requests.add(key);
    return null;
  }
}
