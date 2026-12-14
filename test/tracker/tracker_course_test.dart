import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/models/club.dart';
import 'package:parlo/models/club_distances.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/green.dart';
import 'package:parlo/tracker/tracker_course.dart';
import 'package:parlo/tracker/tracker_protocol.dart';

import '../fakes/fake_tracker_link.dart';

void main() {
  final moossee = parseCourse(
    jsonDecode(File('test/fixtures/moossee_overpass.json').readAsStringSync())
        as Map<String, dynamic>,
    name: 'Golfpark Moossee',
    osmIds: const ['way/164019638', 'way/335066640'],
  );

  test('asciiForTracker: Umlaute ausschreiben, Unbekanntes als ?', () {
    expect(asciiForTracker('Zürich – Dolder'), 'Zuerich - Dolder');
    expect(
      asciiForTracker('Crans-sur-Sierre Sévériano'),
      'Crans-sur-Sierre Severiano',
    );
    expect(asciiForTracker('Golf ⛳'), 'Golf ?');
  });

  group('simplifyOutline', () {
    final ring = [
      for (var i = 0; i < 100; i++) GeoPoint(47 + i / 1e5, 7.5),
      const GeoPoint(47, 7.5), // geschlossen: Ende = Anfang
    ];

    test('höchstens so viele Punkte, gleichmässig verteilt', () {
      final simple = simplifyOutline(ring, 24);
      expect(simple, hasLength(24));
      expect(simple.first, ring.first);
      expect(simple.toSet(), hasLength(24)); // keine doppelten
    });

    test('kleiner Ring bleibt, ohne doppelten Endpunkt', () {
      final small = [...ring.take(5), ring.first];
      expect(simplifyOutline(small, 24), ring.take(5).toList());
    });
  });

  test('Moossee als Paket: klein, jedes Loch mit Grün', () {
    final layout = moossee.layouts.first;
    final json = trackerCourseJson(
      id: 'way/164019638,way/335066640|${layout.name}',
      course: moossee,
      layout: layout,
    );
    expect(json.length, lessThan(20 * 1024));
    final data = jsonDecode(json) as Map<String, dynamic>;
    expect(data['v'], 1);
    expect(data['name'], 'Golfpark Moossee');
    final holes = (data['holes'] as List).cast<Map<String, dynamic>>();
    expect(holes, hasLength(layout.holes.length));
    final greens = greensFor(moossee, layout);
    for (final hole in holes) {
      expect(hole['g'], isNotNull, reason: 'Loch ${hole['n']}');
      expect((hole['o'] as List).length, lessThanOrEqualTo(24));
      // Grün-Mitte auf ~10 cm genau
      final [lat, lon] = (hole['g'] as List).cast<num>();
      final center = greens[hole['n']]!.center;
      expect(
        GeoPoint(lat.toDouble(), lon.toDouble()).distanceTo(center),
        lessThan(0.2),
      );
    }
  });

  test('Bag kommt mit: Schlüssel, Name in ASCII, Meter', () {
    final layout = moossee.layouts.first;
    final json = jsonDecode(
      trackerCourseJson(
        id: 'x',
        course: moossee,
        layout: layout,
        clubs: const [
          ClubDistance(club: Club.driver, meters: 230, shots: 5),
          ClubDistance(club: Club.iron7, meters: 135, shots: 0),
        ],
      ),
    ) as Map<String, dynamic>;
    expect(json['c'], [
      ['driver', 'Driver', 230],
      ['iron7', 'Eisen 7', 135],
    ]);
    // Ohne Bag kein "c"
    final plain = jsonDecode(
      trackerCourseJson(id: 'x', course: moossee, layout: layout),
    ) as Map<String, dynamic>;
    expect(plain.containsKey('c'), isFalse);
  });

  test('sendCourse schickt mit "course" statt "begin"', () async {
    final link = FakeTrackerLink();
    const json = '{"v":1,"name":"Test","holes":[{"n":1}]}';
    await sendCourse(
      link,
      json,
      transfer: FirmwareUpdater(silence: const Duration(milliseconds: 20)),
    );
    expect(link.lastKind, 'course');
    expect(utf8.decode(link.received.toBytes()), json);
  });

  test('Status mit Platz und Loch', () {
    final status = TrackerStatus.fromJson(
      '{"gps":true,"fix":false,"sats":0,"view":3,"lat":0,"lon":0,"bat":90,'
      '"mv":4000,"usb":false,"course":"Golfpark Moossee","hole":4}',
    );
    expect(status.courseName, 'Golfpark Moossee');
    expect(status.hole, 4);
  });
}
