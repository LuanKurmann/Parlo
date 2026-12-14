import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/screens/hole_review_screen.dart';
import 'package:parlo/theme/app_theme.dart';
import 'package:parlo/widgets/hole_map.dart';

void main() {
  // Zwei gerade Löcher nach Norden, je 0.0018 Grad ≈ 200 m.
  const tee = GeoPoint(47.0, 7.5);
  const green = GeoPoint(47.0018, 7.5);
  const course = CourseDetails(
    name: 'Testplatz',
    layouts: [
      CourseLayout(
        name: '9 Loch',
        holes: [
          CourseHole(number: 1, line: [tee, green], par: 4),
          // Loch 2 ohne Spiellinie: keine Karte
          CourseHole(number: 2, line: [], par: 3),
        ],
        boundary: [],
      ),
    ],
    features: [],
  );
  final round = Round(
    courseName: 'Testplatz',
    courseKey: 'way/1',
    layoutName: '9 Loch',
    date: DateTime(2026, 12, 14),
    holes: [
      const HoleScore(
        number: 1,
        par: 4,
        lengthMeters: 200,
        strokes: 4,
        putts: 2,
        shots: [
          Shot(from: tee, to: GeoPoint(47.0012, 7.5), club: Club.driver),
          Shot(from: GeoPoint(47.0012, 7.5), to: green, onGreen: true),
        ],
      ),
      const HoleScore(
        number: 2,
        par: 3,
        lengthMeters: 120,
        strokes: 3,
        putts: 2,
      ),
    ],
  );

  Future<void> pump(WidgetTester tester, {CourseDetails? map = course}) {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: HoleReviewScreen(
          round: round,
          initialIndex: 0,
          course: map,
          layout: map?.layouts.single,
        ),
      ),
    );
  }

  testWidgets('zeigt Karte und Spielverlauf des Lochs', (tester) async {
    await pump(tester);
    expect(find.text('Loch 1 · Par 4'), findsOneWidget);
    final map = tester.widget<HoleMap>(find.byType(HoleMap));
    expect(map.review, isTrue);
    expect(map.shots, hasLength(2));
    expect(find.text('SPIELVERLAUF'), findsOneWidget);
    expect(find.text(Club.driver.label), findsOneWidget);
    expect(find.textContaining('aufs Grün'), findsOneWidget);
    expect(find.text('2 Putts'), findsOneWidget);
    // Kein Hinweis "Tippe, wo dein Ball liegt" im Rückblick
    expect(find.textContaining('Tippe'), findsNothing);
  });

  testWidgets('wechselt das Loch, ohne Spiellinie nur Verlauf', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Nächstes Loch'));
    await tester.pump();
    expect(find.text('Loch 2 · Par 3'), findsOneWidget);
    expect(find.byType(HoleMap), findsNothing);
    expect(find.text('Für dieses Loch gibt es keine Karte.'), findsOneWidget);
    await tester.tap(find.byTooltip('Vorheriges Loch'));
    await tester.pump();
    expect(find.byType(HoleMap), findsOneWidget);
  });

  testWidgets('ohne Platzdaten nur der Verlauf', (tester) async {
    await pump(tester, map: null);
    expect(find.byType(HoleMap), findsNothing);
    expect(find.text(Club.driver.label), findsOneWidget);
  });
}
