import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/models/course_summary.dart';
import 'package:parlo/screens/tracker_screen.dart';
import 'package:parlo/tracker/tracker_course.dart';
import 'package:parlo/tracker/bundled_firmware.dart';
import 'package:parlo/tracker/tracker_protocol.dart';

import '../fakes/fake_tracker_link.dart';

void main() {
  final firmware = BundledFirmware(
    version: '0.2.3',
    bytes: Uint8List.fromList(List.generate(40000, (i) => i % 251)),
  );

  Future<void> show(
    WidgetTester tester,
    FakeTrackerBluetooth bluetooth, {
    TrackerCourseSource? courses,
  }) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: TrackerScreen(
          bluetooth: bluetooth,
          loadFirmware: () async => firmware,
          courses: courses,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('suchen, verbinden, Status sehen und aktualisieren', (
    tester,
  ) async {
    final link = FakeTrackerLink(version: '0.2.2');
    await show(tester, FakeTrackerBluetooth(trackers: {'Parlo Tracker': link}));

    await tester.tap(find.text('Tracker suchen'));
    await tester.pump();
    expect(find.text('GEFUNDEN'), findsOneWidget);

    await tester.tap(find.text('Verbinden'));
    await tester.pump();
    expect(find.text('0.2.2'), findsOneWidget); // auf dem Tracker
    expect(find.text('0.2.3'), findsOneWidget); // in der App

    link.statusController.add(
      TrackerStatus.fromJson(
        '{"gps":true,"fix":true,"sats":6,"view":9,"lat":46.94,"lon":7.42,'
        '"bat":80,"mv":3950,"usb":false}',
      ),
    );
    await tester.pump();
    expect(find.text('46.94000, 7.42000'), findsOneWidget);
    expect(find.text('6 genutzt, 9 in Sicht'), findsOneWidget);
    expect(find.text('80 % · 3.95 V'), findsOneWidget);

    await tester.tap(find.text('Auf 0.2.3 aktualisieren'));
    await tester.pump();
    // Die Übertragung läuft über viele kleine Schritte (Futures); pump
    // lässt die simulierte Zeit laufen, bis der Fake "ok" gesagt hat.
    for (
      var i = 0;
      i < 100 && tester.any(find.textContaining('Update '));
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(link.finished, isTrue);
    expect(link.fastRequested, isTrue);
    expect(link.received.toBytes(), firmware.bytes);
    expect(find.textContaining('Firmware 0.2.3 aufgespielt'), findsOneWidget);
    expect(find.text('Tracker suchen'), findsOneWidget);

    // Suche-Timer (20 s) ablaufen lassen
    await tester.pump(const Duration(seconds: 21));
  });

  testWidgets('gleiche Version: nur "neu aufspielen" anbieten', (tester) async {
    await show(
      tester,
      FakeTrackerBluetooth(
        trackers: {'Parlo Tracker': FakeTrackerLink(version: '0.2.3')},
      ),
    );
    await tester.tap(find.text('Tracker suchen'));
    await tester.pump();
    await tester.tap(find.text('Verbinden'));
    await tester.pump();
    expect(find.text('Firmware neu aufspielen'), findsOneWidget);
    expect(find.textContaining('aktualisieren'), findsNothing);
    await tester.pump(const Duration(seconds: 21));
  });

  testWidgets('Bluetooth aus: Hinweis statt Suche', (tester) async {
    await show(tester, FakeTrackerBluetooth(allowed: false));
    await tester.tap(find.text('Tracker suchen'));
    await tester.pump();
    expect(find.textContaining('Bluetooth ist aus'), findsOneWidget);
  });

  testWidgets('Platz wählen und übertragen', (tester) async {
    final link = FakeTrackerLink(version: '0.3.0');
    final moossee = parseCourse(
      jsonDecode(File('test/fixtures/moossee_overpass.json').readAsStringSync())
          as Map<String, dynamic>,
      name: 'Golfpark Moossee',
      osmIds: const ['way/164019638', 'way/335066640'],
    );
    const summaries = [
      CourseSummary(
        name: 'Golfpark Moossee',
        place: 'Münchenbuchsee',
        latitude: 47.02,
        longitude: 7.47,
        osmIds: ['way/164019638', 'way/335066640'],
      ),
      CourseSummary(
        name: 'Golf Club Bern',
        place: 'Bern',
        latitude: 46.9,
        longitude: 7.4,
        osmIds: ['way/1'],
      ),
    ];
    await show(
      tester,
      FakeTrackerBluetooth(trackers: {'Parlo Tracker': link}),
      courses: TrackerCourseSource(
        courses: summaries,
        load: (_) async => moossee,
      ),
    );
    await tester.tap(find.text('Tracker suchen'));
    await tester.pump();
    await tester.tap(find.text('Verbinden'));
    await tester.pump();
    expect(find.text('keiner'), findsOneWidget);

    await tester.tap(find.text('Platz übertragen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'buchsee');
    await tester.pump();
    expect(find.text('Golf Club Bern'), findsNothing);
    await tester.tap(find.text('Golfpark Moossee'));
    await tester.pumpAndSettle();

    // Moossee hat zwei Plätze: auswählen
    if (tester.any(find.text('Welcher Platz?'))) {
      await tester.tap(find.byType(SimpleDialogOption).first);
      await tester.pumpAndSettle();
    }
    for (var i = 0; i < 100 && link.lastKind == null; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (
      var i = 0;
      i < 100 &&
          tester.any(find.textContaining('Platz ')) &&
          !tester.any(find.textContaining('ist auf dem Tracker'));
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(link.lastKind, 'course');
    expect(link.finished, isTrue);
    final sent = jsonDecode(utf8.decode(link.received.toBytes()));
    expect(sent['name'], 'Golfpark Moossee');
    expect(find.textContaining('ist auf dem Tracker'), findsOneWidget);
    await tester.pump(const Duration(seconds: 21));
  });
}
