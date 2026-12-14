import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/club.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/tracker/tracker_round.dart';

import '../fakes/fake_tracker_link.dart';

import 'package:parlo/tracker/tracker_protocol.dart';
import 'package:parlo/tracker/tracker_sync.dart';
import 'package:parlo/models/round.dart';

const _file = '''
course CA75BC7D.JSN
id way/1,way/2|9 Loch
name Golfpark Moossee 9 Loch
date 2026-12-14T09:30:00Z
hole 1 5 452
hole 2 3 140
hole 3 4 330
shot 0 47.0100000 7.4800000
club 0 0 driver
shot 0 47.0120000 7.4810000
club 0 1 custom:9
shot 0 47.0140000 7.4820000
ball 0 1 47.0150000 7.4825000
putts 0 2
shot 1 47.0200000 7.4900000
ball 1 0 0.0000000 0.0000000
putts 1 1
''';

void main() {
  final now = DateTime(2026, 12, 14, 18);

  group('roundFromTracker', () {
    test('liest Platz, Datum und Löcher', () {
      final round = roundFromTracker(_file, now: now)!;
      expect(round.fromTracker, isTrue);
      expect(round.courseKey, 'way/1,way/2');
      expect(round.layoutName, '9 Loch');
      expect(round.courseName, 'Golfpark Moossee 9 Loch');
      expect(round.date, DateTime.utc(2026, 12, 14, 9, 30).toLocal());
      // Loch 3 ohne Schlag gilt als nicht gespielt
      expect(round.holes.map((h) => h.number), [1, 2]);
    });

    test('Schläge = Schlag-Stellen + Putts, Schläge bis zum Ball', () {
      final hole = roundFromTracker(_file, now: now)!.holes.first;
      expect((hole.par, hole.lengthMeters), (5, 452));
      expect((hole.strokes, hole.putts), (5, 2));
      expect(hole.shots.length, 3);
      expect(hole.shots[0].to, const GeoPoint(47.012, 7.481));
      expect(hole.shots.last.to, const GeoPoint(47.015, 7.4825));
      expect(hole.shots.last.onGreen, isTrue);
      // Fairway kennt der Tracker nicht: zählt nicht für die Quote
      expect(hole.fairway, isNull);
      expect(hole.fairwayRecorded, isFalse);
    });

    test('Schläger über den Schlüssel der App', () {
      final hole = roundFromTracker(
        _file,
        now: now,
        clubFor: (key) => Club.standardByKey(key) ?? Club.unknown(key),
      )!.holes.first;
      expect(hole.shots[0].club, Club.driver);
      expect(hole.shots[1].club?.key, 'custom:9');
      expect(hole.shots[2].club, isNull);
      // Ohne Übersetzer: keine Schläger
      final plain = roundFromTracker(_file, now: now)!.holes.first;
      expect(plain.shots.map((s) => s.club), everyElement(isNull));
    });

    test('Ball ohne Position: letzter Schlag zählt, aber ohne Distanz', () {
      final hole = roundFromTracker(_file, now: now)!.holes[1];
      expect((hole.strokes, hole.putts), (2, 1));
      expect(hole.shots, isEmpty);
    });

    test('ohne GPS-Zeit gilt jetzt', () {
      final text = _file.replaceFirst(RegExp(r'date .*\n'), '');
      expect(roundFromTracker(text, now: now)!.date, now);
    });

    test('nichts gespielt: keine Runde', () {
      expect(
        roundFromTracker('course X\nid a|b\nhole 1 4 300\n', now: now),
        isNull,
      );
    });
  });

  group('Abholen', () {
    test('TrackerRounds holt eine Datei in Stücken', () async {
      final link = FakeTrackerLink(rounds: {'R0001': _file})..partSize = 17;
      final rounds = TrackerRounds(link);
      expect(await rounds.list(), ['R0001']);
      expect(await rounds.fetch('R0001'), _file);
      await rounds.markSent('R0001');
      expect(link.sentRounds, ['R0001']);
      expect(await rounds.list(), isEmpty);
    });

    test('TrackerRoundSync speichert und meldet übertragen', () async {
      final link = FakeTrackerLink(
        rounds: {'R0001': _file, 'R0002': 'course X\nid a|b\nhole 1 4 0\n'},
      );
      final saved = <Round>[];
      final sync = TrackerRoundSync(
        bluetooth: FakeTrackerBluetooth(trackers: {'Parlo Tracker': link}),
        save: (round) async => saved.add(round),
        clock: () => now,
      );
      final imported = await sync.runOnce();
      expect(imported, hasLength(1));
      expect(saved.single.courseKey, 'way/1,way/2');
      // Auch die leere Runde gilt als übertragen, sonst käme sie immer wieder
      expect(link.sentRounds, ['R0001', 'R0002']);
    });

    test('Speichern schlägt fehl: Runde bleibt auf dem Tracker', () async {
      final link = FakeTrackerLink(rounds: {'R0001': _file});
      final sync = TrackerRoundSync(
        bluetooth: FakeTrackerBluetooth(trackers: {'Parlo Tracker': link}),
        save: (_) async => throw Exception('voll'),
        clock: () => now,
      );
      expect(await sync.runOnce(), isEmpty);
      expect(link.sentRounds, isEmpty);
    });

    test('ohne Erlaubnis oder bei offenem Tracker-Bildschirm nichts', () async {
      final link = FakeTrackerLink(rounds: {'R0001': _file});
      var sync = TrackerRoundSync(
        bluetooth: FakeTrackerBluetooth(
          allowed: false,
          trackers: {'Parlo Tracker': link},
        ),
        save: (_) async {},
      );
      expect(await sync.runOnce(), isEmpty);
      sync = TrackerRoundSync(
        bluetooth: FakeTrackerBluetooth(trackers: {'Parlo Tracker': link}),
        save: (_) async {},
      );
      TrackerRoundSync.paused = true;
      addTearDown(() => TrackerRoundSync.paused = false);
      expect(await sync.runOnce(), isEmpty);
      expect(link.rounds, contains('R0001'));
    });
  });
}
