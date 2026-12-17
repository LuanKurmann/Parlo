import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parlo/data/course_repository.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/osm/overpass_client.dart';
import 'package:parlo/data/settings_repository.dart';
import 'package:parlo/models/course.dart';

void main() {
  const ids = ['way/164019638', 'way/335066640'];
  final fixture = File('test/fixtures/moossee_overpass.json')
      .readAsStringSync();

  late AppDatabase db;
  late int requests;
  late CourseRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    requests = 0;
    final mock = MockClient((_) async {
      requests++;
      return http.Response.bytes(utf8.encode(fixture), 200);
    });
    repo = CourseRepository(
      db,
      overpass: OverpassClient(client: mock, wait: (_) async {}),
    );
  });
  tearDown(() => db.close());

  test('lädt einmal aus OSM, danach aus der Datenbank', () async {
    expect(await repo.loadSaved(ids), isNull);

    final first = await repo.details(name: 'Golfpark Moossee', osmIds: ids);
    final second = await repo.details(name: 'Golfpark Moossee', osmIds: ids);

    expect(requests, 1);
    expect(second.layouts.first.holes, hasLength(18));
    expect(second.features.length, first.features.length);
  });

  test('JSON hin und zurück verliert nichts', () async {
    final course = await repo.details(name: 'Golfpark Moossee', osmIds: ids);
    final copy = CourseDetails.fromJson(
      jsonDecode(jsonEncode(course.toJson())) as Map<String, dynamic>,
    );

    final hole = course.layouts.first.hole(18)!;
    final hole2 = copy.layouts.first.hole(18)!;
    expect(hole2.par, hole.par);
    expect(hole2.lengthMeters, hole.lengthMeters);
    expect(copy.features.last.kind, course.features.last.kind);
    expect(copy.layouts.map((l) => l.name), ['18 Loch', '9 Loch']);
  });

  test('ergänztes Loch bleibt gespeichert', () async {
    var course = await repo.details(name: 'Golfpark Moossee', osmIds: ids);
    // Loch 5 so tun, als hätte OSM es nicht, und von Hand ergänzen.
    final layout = course.layouts.first;
    final without = CourseLayout(
      name: layout.name,
      boundary: layout.boundary,
      holes: layout.holes.where((h) => h.number != 5).toList(),
    );
    expect(without.holesToComplete, [5]);
    expect(without.isComplete, isFalse);
    expect(without.par, isNull);

    final completed = without.withHole(
      const CourseHole(number: 5).withPar(5, lengthMeters: 450),
    );
    course = course.withLayout(0, completed);
    await repo.save(ids, course);

    final loaded = (await repo.loadSaved(ids))!.layouts.first;
    expect(loaded.isComplete, isTrue);
    expect(loaded.hole(5)!.par, 5);
    expect(loaded.hole(5)!.lengthMeters, 450);
    expect(loaded.hole(5)!.hasLine, isFalse);
    expect(loaded.par, 72);
  });

  test('Neu laden: frische OSM-Daten, ergänztes Loch bleibt', () async {
    var course = await repo.details(name: 'Golfpark Moossee', osmIds: ids);
    // Gespeicherter Stand: Loch 5 fehlte und wurde von Hand ergänzt.
    final layout = course.layouts.first;
    course = course.withLayout(
      0,
      CourseLayout(
        name: layout.name,
        boundary: layout.boundary,
        holes: [
          ...layout.holes.where((h) => h.number != 5),
          const CourseHole(number: 5, par: 5, manualLengthMeters: 450),
        ]..sort((a, b) => a.number.compareTo(b.number)),
      ),
    );
    await repo.save(ids, course);

    final reloaded = await repo.reload(name: 'Golfpark Moossee', osmIds: ids);
    expect(requests, 2);
    // OSM hat Loch 5 jetzt (mit Linie); die eigene Länge bleibt.
    final hole5 = reloaded.layouts.first.hole(5)!;
    expect(hole5.hasLine, isTrue);
    expect(hole5.lengthMeters, 450);
    expect((await repo.loadSaved(ids))!.layouts.first.hole(5)!.hasLine, isTrue);
  });

  test('Neu laden fehlgeschlagen: gespeicherter Stand bleibt', () async {
    await repo.details(name: 'Golfpark Moossee', osmIds: ids);
    final failing = CourseRepository(
      db,
      overpass: OverpassClient(
        client: MockClient((_) async => http.Response('busy', 504)),
        wait: (_) async {},
      ),
    );
    await expectLater(
      failing.reload(name: 'Golfpark Moossee', osmIds: ids),
      throwsA(isA<OverpassException>()),
    );
    expect((await repo.loadSaved(ids))!.layouts.first.holes, hasLength(18));
  });

  test('Neu laden ohne Löcher in OSM: gespeicherter Stand bleibt', () async {
    await repo.details(name: 'Golfpark Moossee', osmIds: ids);
    final empty = CourseRepository(
      db,
      overpass: OverpassClient(
        client: MockClient((_) async => http.Response('{"elements": []}', 200)),
        wait: (_) async {},
      ),
    );
    await expectLater(
      empty.reload(name: 'Golfpark Moossee', osmIds: ids),
      throwsA(isA<OverpassException>()),
    );
    expect((await repo.loadSaved(ids))!.layouts.first.holes, hasLength(18));
  });

  test('Server überlastet: Fehler, nichts gespeichert', () async {
    final failing = CourseRepository(
      db,
      overpass: OverpassClient(
        client: MockClient((_) async => http.Response('busy', 504)),
        wait: (_) async {},
      ),
    );
    await expectLater(
      failing.details(name: 'X', osmIds: ids),
      throwsA(isA<OverpassException>()),
    );
    expect(await repo.loadSaved(ids), isNull);
  });

  test('Migration von Version 3 behält die Einstellungen', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL);
          INSERT INTO app_settings VALUES (1, 'yards');
          PRAGMA user_version = 3;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);

    final settings = await SettingsRepository(old).load();
    expect(settings.distanceUnit.name, 'yards');
    final courses = CourseRepository(old);
    expect(await courses.loadSaved(ids), isNull);
  });

  group('mitgelieferte Plätze', () {
    const bundledCourse = CourseDetails(
      name: 'Golfpark Moossee',
      features: [],
      layouts: [
        CourseLayout(
          name: '18 Loch',
          boundary: [],
          holes: [CourseHole(number: 1, par: 4)],
        ),
      ],
    );
    late List<List<String>> asked;

    CourseRepository withBundle() {
      asked = [];
      return CourseRepository(
        db,
        overpass: OverpassClient(
          client: MockClient((_) async {
            requests++;
            return http.Response.bytes(utf8.encode(fixture), 200);
          }),
          wait: (_) async {},
        ),
        bundled: (osmIds) async {
          asked.add(osmIds);
          return osmIds == ids ? bundledCourse : null;
        },
      );
    }

    test('öffnet ohne Internet und ohne zu speichern', () async {
      final repo = withBundle();
      final course = await repo.details(name: 'Golfpark Moossee', osmIds: ids);
      expect(course.layouts.single.hole(1)!.par, 4);
      expect(requests, 0);
      expect(await repo.loadSaved(ids), isNull);
    });

    test('Gespeichertes (z. B. ergänzt) geht vor', () async {
      final repo = withBundle();
      await repo.save(
        ids,
        const CourseDetails(
          name: 'Golfpark Moossee',
          layouts: [],
          features: [],
        ),
      );
      final course = await repo.details(name: 'Golfpark Moossee', osmIds: ids);
      expect(course.layouts, isEmpty);
      expect(asked, isEmpty);
    });

    test('nicht mitgeliefert: aus OSM', () async {
      final repo = withBundle();
      await repo.details(name: 'Anderer Platz', osmIds: const ['way/1']);
      expect(requests, 1);
    });

    // Für Runden (Karte, Distanz zum Grün): nie übers Netz.
    test('loadLocal: mitgeliefert, ohne Internet', () async {
      final repo = withBundle();
      final course = await repo.loadLocal(ids);
      expect(course!.layouts.single.hole(1)!.par, 4);
      expect(requests, 0);
    });

    test('loadLocal: Gespeichertes geht vor', () async {
      final repo = withBundle();
      await repo.save(
        ids,
        const CourseDetails(
          name: 'Golfpark Moossee',
          layouts: [],
          features: [],
        ),
      );
      expect((await repo.loadLocal(ids))!.layouts, isEmpty);
      expect(asked, isEmpty);
    });

    test('kaputt gespeichert: mitgeliefert statt Absturz', () async {
      final repo = withBundle();
      await repo.save(ids, bundledCourse);
      await db.customStatement("UPDATE courses SET data = '{\"name\": 7' ");
      expect(await repo.loadSaved(ids), isNull);
      expect((await repo.loadLocal(ids))!.layouts.single.name, '18 Loch');
    });

    test('loadLocal: unbekannt gibt null, ohne Internet', () async {
      final repo = withBundle();
      expect(await repo.loadLocal(const ['way/1']), isNull);
      expect(requests, 0);
    });
  });
}
