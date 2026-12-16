import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/screens/stats_screen.dart';
import 'package:parlo/theme/app_theme.dart';
import 'package:parlo/widgets/trend_chart.dart';

void main() {
  final today = DateTime(2026, 12, 12, 18);

  /// Runde mit [extra] Schlägen über Par auf Loch 1.
  Round round(int day, int extra) {
    var r = DemoCourse.newRound(date: DateTime(2026, 12, day));
    var hole = r.holes[0];
    for (var i = 0; i < extra; i++) {
      hole = hole.addStroke();
    }
    return r.updateHole(0, hole);
  }

  Future<void> pumpStats(WidgetTester tester, List<Round> rounds) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: StatsScreen(rounds: rounds, today: today),
          ),
        ),
      );

  testWidgets('ohne Runden: Hinweis statt Zahlen', (tester) async {
    await pumpStats(tester, []);

    expect(find.textContaining('Noch keine Zahlen'), findsOneWidget);
    expect(find.text('FAIRWAYS'), findsNothing);
  });

  testWidgets('eine Runde: Zahlen, aber noch kein Diagramm', (tester) async {
    await pumpStats(tester, [round(12, 0)]);

    expect(find.text('100 %'), findsOneWidget);
    expect(find.text('2.0'), findsOneWidget); // Putts pro Loch
    expect(find.text('0.0'), findsOneWidget); // Strafen pro Runde
    expect(find.textContaining('Ab zwei Runden'), findsOneWidget);
    expect(find.byType(TrendChart), findsNothing);
  });

  testWidgets('mehrere Runden: Verlauf von alt nach neu', (tester) async {
    // Absichtlich nicht nach Datum sortiert übergeben.
    await pumpStats(tester, [round(12, 1), round(5, 4), round(8, 2)]);

    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text('Bestes +1'), findsOneWidget);
    expect(find.text('Sa, 5. Dez. +4'), findsOneWidget);
    expect(find.text('Heute +1'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Verlauf von +4 auf +1 zum Par'),
      findsOneWidget,
    );
  });

  testWidgets('Schlägerdistanzen: gemessen und Standard', (tester) async {
    // Drei Eisen-7-Schläge von ca. 140 m.
    var r = DemoCourse.newRound(date: DateTime(2026, 12, 12));
    for (var i = 0; i < 3; i++) {
      r = r.updateHole(
        i,
        r.holes[i].addShot(
          const Shot(
            from: GeoPoint(47, 7.5),
            to: GeoPoint(47.00126, 7.5),
            club: Club.iron7,
          ),
        ),
      );
    }
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatsScreen(
            rounds: [r],
            today: today,
            bag: const [Club.driver, Club.iron7],
            distanceUnit: DistanceUnit.yards,
          ),
        ),
      ),
    );

    expect(find.text('SCHLÄGERDISTANZEN'), findsOneWidget);
    expect(find.text('gemessen · 3 Schläge'), findsOneWidget);
    expect(find.text('153 yd'), findsOneWidget); // 140 m
    expect(find.text('Standard'), findsOneWidget); // Driver
    expect(find.text('230 yd'), findsOneWidget); // 210 m
  });
  testWidgets('Abschlag wählen: Verlauf nur mit seinen Runden', (tester) async {
    Round teed(Round r, String? tee) =>
        Round(courseName: r.courseName, date: r.date, holes: r.holes, tee: tee);
    await pumpStats(tester, [
      teed(round(5, 4), 'Gelb'),
      teed(round(8, 2), '58'),
      teed(round(10, 3), null),
      teed(round(12, 1), '58'),
    ]);

    // Zuletzt gespielter Abschlag zuerst, "Alle" vorgewählt.
    expect(find.text('ABSCHLAG'), findsOneWidget);
    expect(find.text('Bestes +1'), findsOneWidget);
    expect(find.text('Sa, 5. Dez. +4'), findsOneWidget);
    final pills = tester
        .widgetList<Text>(
          find.descendant(of: find.byType(Wrap), matching: find.byType(Text)),
        )
        .map((t) => t.data);
    expect(pills, ['Alle', '58', 'Gelb']);

    await tester.tap(find.text('Gelb'));
    await tester.pump();
    expect(find.text('Bestes +4'), findsOneWidget);
    expect(find.textContaining('Ab zwei Runden'), findsOneWidget);

    await tester.tap(find.text('58'));
    await tester.pump();
    expect(find.text('Bestes +1'), findsOneWidget);
    expect(find.text('Di, 8. Dez. +2'), findsOneWidget);

    await tester.tap(find.text('Alle'));
    await tester.pump();
    expect(find.text('Sa, 5. Dez. +4'), findsOneWidget);
  });

  testWidgets('ohne Abschläge: keine Auswahl', (tester) async {
    await pumpStats(tester, [round(12, 1), round(5, 4)]);
    expect(find.text('ABSCHLAG'), findsNothing);
  });
}
