import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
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
                  hole: hole,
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
}
