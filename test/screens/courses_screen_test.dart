import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course_summary.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/services/location_service.dart';
import 'package:parlo/screens/courses_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  CourseSummary course(
    String name,
    String place, {
    double lat = 47,
    double lon = 7.5,
  }) => CourseSummary(
    name: name,
    place: place,
    latitude: lat,
    longitude: lon,
    osmIds: const ['way/1'],
  );

  final courses = [
    course('Dolder Golfclub Zürich', 'Zürich', lat: 47.37, lon: 8.57),
    course('Golf Rastenmoos', 'Neuenkirch', lat: 47.10, lon: 8.23),
    course('Golfpark Moossee', 'Münchenbuchsee', lat: 47.02, lon: 7.46),
  ];

  Future<void> pumpCourses(
    WidgetTester tester, {
    ValueChanged<CourseSummary>? onOpen,
    GeoPoint? position,
    LocationAccess? access,
    VoidCallback? onRequest,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: CoursesScreen(
          courses: courses,
          onOpenCourse: onOpen,
          position: position,
          locationAccess: access,
          onRequestLocation: onRequest,
        ),
      ),
    ),
  );

  /// Namen der Plätze in der angezeigten Reihenfolge (von oben nach unten).
  List<String> shownOrder(WidgetTester tester) {
    final names = courses.map((c) => c.name).toSet();
    final found = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .whereType<String>()
        .where(names.contains)
        .toList();
    return found;
  }

  testWidgets('zeigt alle Plätze mit Ort und Quellenangabe', (tester) async {
    await pumpCourses(tester);

    expect(find.text('3 PLÄTZE'), findsOneWidget);
    expect(find.text('Golfpark Moossee'), findsOneWidget);
    expect(find.text('Münchenbuchsee'), findsOneWidget);
    expect(find.text('Platzdaten © OpenStreetMap-Mitwirkende'), findsOneWidget);
  });

  testWidgets('Suche filtert die Liste', (tester) async {
    await pumpCourses(tester);

    await tester.enterText(find.byType(TextField), 'moos');
    await tester.pump();

    // "moos" passt auf Moossee und Rastenmoos, nicht auf Dolder.
    expect(find.text('2 PLÄTZE'), findsOneWidget);
    expect(find.text('Dolder Golfclub Zürich'), findsNothing);

    await tester.enterText(find.byType(TextField), 'munchenbuchsee');
    await tester.pump();
    expect(find.text('1 PLATZ'), findsOneWidget);
  });

  testWidgets('nichts gefunden: Hinweis statt Liste', (tester) async {
    await pumpCourses(tester);

    await tester.enterText(find.byType(TextField), 'St. Andrews');
    await tester.pump();

    expect(find.text('Keinen Platz gefunden'), findsOneWidget);
    expect(find.textContaining('PLÄTZE'), findsNothing);
  });

  testWidgets('Tippen öffnet den Platz', (tester) async {
    CourseSummary? opened;
    await pumpCourses(tester, onOpen: (c) => opened = c);

    await tester.tap(find.text('Golfpark Moossee'));
    expect(opened?.place, 'Münchenbuchsee');
  });

  testWidgets('mit Standort: nächster Platz zuerst, mit Entfernung', (
    tester,
  ) async {
    // In Bern: Moossee ist am nächsten, Zürich am weitesten.
    await pumpCourses(
      tester,
      position: const GeoPoint(46.95, 7.45),
      access: LocationAccess.granted,
    );

    expect(shownOrder(tester), [
      'Golfpark Moossee',
      'Golf Rastenmoos',
      'Dolder Golfclub Zürich',
    ]);
    expect(find.text('3 PLÄTZE · NÄCHSTE ZUERST'), findsOneWidget);
    expect(find.text('7.8 km'), findsOneWidget); // Bern – Moossee
    expect(find.textContaining('Standort'), findsNothing);
  });

  testWidgets('ohne Erlaubnis: Hinweis mit Knopf', (tester) async {
    var asked = 0;
    await pumpCourses(
      tester,
      access: LocationAccess.denied,
      onRequest: () => asked++,
    );

    expect(find.text('Plätze in deiner Nähe zuerst anzeigen?'), findsOneWidget);
    await tester.tap(find.text('Standort freigeben'));
    expect(asked, 1);
    // Ohne Standort alphabetisch.
    expect(shownOrder(tester).first, 'Dolder Golfclub Zürich');
  });

  testWidgets('dauerhaft abgelehnt: Verweis auf Einstellungen', (tester) async {
    await pumpCourses(tester, access: LocationAccess.deniedForever);
    expect(find.text('Einstellungen öffnen'), findsOneWidget);
  });

  testWidgets('Standort-Hinweis passt aufs iPhone SE', (tester) async {
    tester.view.physicalSize = const Size(320, 568); // kleinstes iPhone
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpCourses(tester, access: LocationAccess.deniedForever);
    expect(tester.takeException(), isNull);
    expect(find.text('Golfpark Moossee'), findsOneWidget);
  });
}
