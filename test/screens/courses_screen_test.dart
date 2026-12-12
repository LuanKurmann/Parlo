import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course_summary.dart';
import 'package:parlo/screens/courses_screen.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  CourseSummary course(String name, String place) => CourseSummary(
    name: name,
    place: place,
    latitude: 47,
    longitude: 7.5,
    osmIds: const ['way/1'],
  );

  final courses = [
    course('Dolder Golfclub Zürich', 'Zürich'),
    course('Golf Rastenmoos', 'Neuenkirch'),
    course('Golfpark Moossee', 'Münchenbuchsee'),
  ];

  Future<void> pumpCourses(
    WidgetTester tester, {
    ValueChanged<CourseSummary>? onOpen,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: CoursesScreen(courses: courses, onOpenCourse: onOpen),
      ),
    ),
  );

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
}
