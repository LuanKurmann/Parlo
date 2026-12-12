import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/theme/app_theme.dart';
import 'package:parlo/widgets/hole_sheet.dart';

void main() {
  const tee = GeoPoint(47, 7.5);
  const fairway = GeoPoint(47.002, 7.5); // 222 m
  const green = GeoPoint(47.003, 7.5); // weitere 111 m

  Future<void> pumpSheet(
    WidgetTester tester,
    HoleScore hole, {
    DistanceUnit unit = DistanceUnit.meters,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: HoleSheet(hole: hole, unit: unit),
      ),
    ),
  );

  final played = HoleScore.start(number: 7, par: 4, lengthMeters: 340)
      .addShot(const Shot(from: tee, to: fairway, club: Club.driver))
      .addPenalty(PenaltyType.water)
      .addShot(const Shot(from: fairway, to: green, onGreen: true));

  testWidgets('Schläge, Putts und Strafschläge', (tester) async {
    await pumpSheet(tester, played);

    expect(find.text('Loch 7 · Par 4'), findsOneWidget);
    expect(find.text('5 Schläge · 2 Putts · Bogey'), findsOneWidget);
    expect(find.text('Driver'), findsOneWidget);
    expect(find.text('222 m'), findsOneWidget);
    expect(find.text('Schlag'), findsOneWidget); // ohne Schläger
    expect(find.text('111 m · aufs Grün'), findsOneWidget);
    expect(find.text('Wasser'), findsOneWidget);
  });

  testWidgets('Drop: eigene Zeile, Schläge zählen ohne Drop', (tester) async {
    final hole = HoleScore.start(number: 3, par: 4, lengthMeters: 340)
        .addShot(const Shot(from: tee, to: fairway, club: Club.driver))
        .addPenalty(PenaltyType.outOfBounds)
        .addShot(
          const Shot(
            from: fairway,
            to: tee,
            drop: PenaltyType.outOfBounds,
            back: true,
          ),
        )
        .addShot(const Shot(from: tee, to: fairway, club: Club.wood3));
    await pumpSheet(tester, hole);

    expect(find.text('Drop · Aus'), findsOneWidget);
    expect(find.text('Alte Stelle'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // Holz 3 ist Schlag 2
    expect(find.text('3'), findsNothing);
  });

  testWidgets('in Yards', (tester) async {
    await pumpSheet(tester, played, unit: DistanceUnit.yards);
    expect(find.text('243 yd'), findsOneWidget);
  });

  testWidgets('ohne Schläge: Hinweis', (tester) async {
    await pumpSheet(
      tester,
      HoleScore.start(number: 1, par: 3, lengthMeters: 150),
    );
    expect(find.text('Keine Schläge auf der Karte erfasst.'), findsOneWidget);
    expect(find.text('3 Schläge · 2 Putts · Par'), findsOneWidget);
  });
}
