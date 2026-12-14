import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/shot.dart';

void main() {
  late AppDatabase db;
  late RoundRepository repo;

  // setUp läuft vor jedem Test: frische, leere Datenbank im Arbeitsspeicher.
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = RoundRepository(db);
  });

  // tearDown läuft nach jedem Test: Datenbank wieder schliessen.
  tearDown(() => db.close());

  // Datum ohne Millisekunden: Drift speichert Zeiten auf die Sekunde genau.
  Round sampleRound({DateTime? date}) {
    var round = DemoCourse.newRound(
      date: date ?? DateTime(2026, 12, 12, 9, 30),
    );
    round = round.updateHole(
      0,
      round.holes[0]
          .addPenalty(PenaltyType.water)
          .addPenalty(PenaltyType.ruleBreach)
          .setFairway(Fairway.left),
    );
    return round.updateHole(1, round.holes[1].removeStroke().removePutt());
  }

  test('am Anfang ist alles leer', () async {
    expect(await repo.loadFinishedRounds(), isEmpty);
    expect(await repo.loadPausedRound(), isNull);
  });

  test('fertige Runde speichern und genau so wieder laden', () async {
    final original = sampleRound();
    await repo.saveFinishedRound(original);

    final loaded = (await repo.loadFinishedRounds()).single;
    expect(loaded.courseName, original.courseName);
    expect(loaded.date, original.date);
    expect(loaded.holes, hasLength(9));
    expect(loaded.totalStrokes, original.totalStrokes);
    expect(loaded.totalPutts, original.totalPutts);

    final hole1 = loaded.holes[0];
    expect(hole1.strokes, 7); // Par 4 + Wasser (1) + Regelverstoss (2)
    expect(hole1.fairway, Fairway.left);
    // Reihenfolge der Strafschläge bleibt erhalten.
    expect(hole1.penalties, [PenaltyType.water, PenaltyType.ruleBreach]);

    expect(loaded.holes[1].fairway, isNull); // Par 3
    // 2 Schläge: Putts erst auf 1 gekürzt, dann removePutt -> 0.
    expect(loaded.holes[1].strokes, 2);
    expect(loaded.holes[1].putts, 0);
  });

  test('fertige Runden: neueste zuerst', () async {
    await repo.saveFinishedRound(sampleRound(date: DateTime(2026, 12, 1)));
    await repo.saveFinishedRound(sampleRound(date: DateTime(2026, 12, 10)));
    await repo.saveFinishedRound(sampleRound(date: DateTime(2026, 12, 5)));

    final dates = (await repo.loadFinishedRounds()).map((r) => r.date.day);
    expect(dates, [10, 5, 1]);
  });

  test('pausierte Runde speichern und mit Loch laden', () async {
    await repo.savePausedRound(sampleRound(), 3);

    final paused = await repo.loadPausedRound();
    expect(paused, isNotNull);
    expect(paused!.holeIndex, 3);
    expect(paused.round.holes[0].penalties, hasLength(2));

    // Pausierte Runden zählen nicht als fertig.
    expect(await repo.loadFinishedRounds(), isEmpty);
  });

  test('neue Pause ersetzt die alte', () async {
    await repo.savePausedRound(sampleRound(), 2);
    await repo.savePausedRound(sampleRound(), 6);

    expect((await repo.loadPausedRound())!.holeIndex, 6);
  });

  test('fertige Runde löscht die pausierte', () async {
    await repo.savePausedRound(sampleRound(), 4);
    await repo.saveFinishedRound(sampleRound());

    expect(await repo.loadPausedRound(), isNull);
    expect(await repo.loadFinishedRounds(), hasLength(1));
  });

  test('clearPausedRound löscht auch Löcher und Strafschläge', () async {
    await repo.savePausedRound(sampleRound(), 1);
    await repo.clearPausedRound();

    expect(await repo.loadPausedRound(), isNull);
    // Dank "cascade" bleiben keine verwaisten Zeilen zurück.
    expect(await db.select(db.holes).get(), isEmpty);
    expect(await db.select(db.penalties).get(), isEmpty);
  });

  test('Runde merkt sich Anlage und Platz', () async {
    final demo = sampleRound();
    final round = Round(
      courseName: 'Golfpark Moossee · 18 Loch',
      courseKey: 'way/164019638,way/335066640',
      layoutName: '18 Loch',
      date: demo.date,
      holes: demo.holes,
    );
    await repo.savePausedRound(round, 3);
    final paused = (await repo.loadPausedRound())!.round;
    expect(paused.courseKey, 'way/164019638,way/335066640');
    expect(paused.layoutName, '18 Loch');

    // Auch nach einer Änderung (updateHole) bleibt der Platz erhalten.
    final changed = paused.updateHole(0, paused.holes[0].addStroke());
    await repo.saveFinishedRound(changed);
    final finished = (await repo.loadFinishedRounds()).single;
    expect(finished.layoutName, '18 Loch');
  });

  test('Migration von Version 4: alte Runden ohne Platz', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL);
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          INSERT INTO rounds VALUES (1, 'Golfclub Sonnenberg', 1765530000, 1, 0);
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit');
          PRAGMA user_version = 4;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);

    final rounds = await RoundRepository(old).loadFinishedRounds();
    expect(rounds.single.courseName, 'Golfclub Sonnenberg');
    expect(rounds.single.courseKey, isNull);
    expect(rounds.single.holes.single.strokes, 5);
  });

  test('Schläge mit Schläger werden gespeichert', () async {
    const drive = Shot(
      from: GeoPoint(47.0001234, 7.5004321),
      to: GeoPoint(47.002, 7.5),
      club: Club.driver,
    );
    const putt = Shot(
      from: GeoPoint(47.002, 7.5),
      to: GeoPoint(47.003, 7.5001),
      onGreen: true,
    );
    var round = DemoCourse.newRound(date: DateTime(2026, 12, 12, 9, 30));
    round = round.updateHole(0, round.holes[0].addShot(drive).addShot(putt));
    await repo.savePausedRound(round, 0);

    final hole = (await repo.loadPausedRound())!.round.holes[0];
    expect(hole.shots, hasLength(2));
    expect(hole.shots[0].from, drive.from);
    expect(hole.shots[0].club, Club.driver);
    expect(hole.shots[1].club, isNull);
    expect(hole.shots[1].onGreen, isTrue);
    expect(hole.strokes, 4);
    expect(round.holes[1].shots, isEmpty);
  });

  test('Drops werden gespeichert', () async {
    const pond = GeoPoint(47.002, 7.5);
    const drop = Shot(
      from: pond,
      to: GeoPoint(47.0021, 7.5003),
      drop: PenaltyType.water,
    );
    const back = Shot(
      from: GeoPoint(47.0021, 7.5003),
      to: GeoPoint(47, 7.5),
      drop: PenaltyType.outOfBounds,
      back: true,
    );
    var round = DemoCourse.newRound(date: DateTime(2026, 12, 12, 9, 30));
    round = round.updateHole(
      0,
      round.holes[0]
          .addShot(const Shot(from: GeoPoint(47, 7.5), to: pond))
          .addPenalty(PenaltyType.water)
          .addShot(drop)
          .addPenalty(PenaltyType.outOfBounds)
          .addShot(back),
    );
    await repo.savePausedRound(round, 0);

    final hole = (await repo.loadPausedRound())!.round.holes[0];
    expect(hole.shots.map((s) => (s.drop, s.back)), [
      (null, false),
      (PenaltyType.water, false),
      (PenaltyType.outOfBounds, true),
    ]);
    expect(hole.strokes, 5); // 3 Schläge + 2 Strafen
  });

  test('Migration von Version 9: Schläge bekommen Drop-Spalten', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL, "start_with_map" INTEGER NOT NULL DEFAULT 0 CHECK ("start_with_map" IN (0, 1)), "aerial" INTEGER NOT NULL DEFAULT 0 CHECK ("aerial" IN (0, 1)));
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          CREATE TABLE "shots" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "from_lat" REAL NOT NULL, "from_lon" REAL NOT NULL, "to_lat" REAL NOT NULL, "to_lon" REAL NOT NULL, "club" TEXT NULL, "on_green" INTEGER NOT NULL CHECK ("on_green" IN (0, 1)));
          CREATE TABLE "custom_clubs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "meters" INTEGER NOT NULL);
          CREATE TABLE "bag_clubs" ("club_key" TEXT NOT NULL, "position" INTEGER NOT NULL, PRIMARY KEY ("club_key"));
          INSERT INTO rounds VALUES (1, 'Golfpark Moossee', 1765530000, 1, 0, 'way/1', '18 Loch');
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 4, 2, 'hit');
          INSERT INTO shots VALUES (1, 1, 0, 47, 7.5, 47.002, 7.5, 'driver', 0);
          PRAGMA user_version = 9;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);

    final shot = (await RoundRepository(
      old,
    ).loadFinishedRounds()).single.holes.single.shots.single;
    expect(shot.club, Club.driver);
    expect(shot.isDrop, isFalse);
    expect(shot.back, isFalse);
  });

  test('Migration von Version 11: Löcher bekommen Aufgehoben & Co.', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL, "start_with_map" INTEGER NOT NULL DEFAULT 0 CHECK ("start_with_map" IN (0, 1)), "aerial" INTEGER NOT NULL DEFAULT 0 CHECK ("aerial" IN (0, 1)), "nine_holes" INTEGER NOT NULL DEFAULT 0 CHECK ("nine_holes" IN (0, 1)), "animations" INTEGER NOT NULL DEFAULT 1 CHECK ("animations" IN (0, 1)));
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          CREATE TABLE "shots" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "from_lat" REAL NOT NULL, "from_lon" REAL NOT NULL, "to_lat" REAL NOT NULL, "to_lon" REAL NOT NULL, "club" TEXT NULL, "on_green" INTEGER NOT NULL CHECK ("on_green" IN (0, 1)), "drop_for" TEXT NULL, "drop_back" INTEGER NOT NULL DEFAULT 0 CHECK ("drop_back" IN (0, 1)));
          CREATE TABLE "custom_clubs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "meters" INTEGER NOT NULL);
          CREATE TABLE "bag_clubs" ("club_key" TEXT NOT NULL, "position" INTEGER NOT NULL, PRIMARY KEY ("club_key"));
          INSERT INTO rounds VALUES (1, 'Golfpark Moossee', 1765530000, 1, 0, 'way/1', '18 Loch');
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit');
          PRAGMA user_version = 11;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);

    final hole = (await RoundRepository(
      old,
    ).loadFinishedRounds()).single.holes.single;
    expect(hole.strokes, 5);
    expect(
      (hole.pickedUp, hole.holedOut, hole.manualStrokes),
      (false, false, null),
    );
  });

  test('Migration von Version 12: Runden sind nicht vom Tracker', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL, "picked_up" INTEGER NOT NULL DEFAULT 0 CHECK ("picked_up" IN (0, 1)), "holed_out" INTEGER NOT NULL DEFAULT 0 CHECK ("holed_out" IN (0, 1)), "manual_strokes" INTEGER NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL, "start_with_map" INTEGER NOT NULL DEFAULT 0 CHECK ("start_with_map" IN (0, 1)), "aerial" INTEGER NOT NULL DEFAULT 0 CHECK ("aerial" IN (0, 1)), "nine_holes" INTEGER NOT NULL DEFAULT 0 CHECK ("nine_holes" IN (0, 1)), "animations" INTEGER NOT NULL DEFAULT 1 CHECK ("animations" IN (0, 1)));
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          CREATE TABLE "shots" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "from_lat" REAL NOT NULL, "from_lon" REAL NOT NULL, "to_lat" REAL NOT NULL, "to_lon" REAL NOT NULL, "club" TEXT NULL, "on_green" INTEGER NOT NULL CHECK ("on_green" IN (0, 1)), "drop_for" TEXT NULL, "drop_back" INTEGER NOT NULL DEFAULT 0 CHECK ("drop_back" IN (0, 1)));
          CREATE TABLE "custom_clubs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "meters" INTEGER NOT NULL);
          CREATE TABLE "bag_clubs" ("club_key" TEXT NOT NULL, "position" INTEGER NOT NULL, PRIMARY KEY ("club_key"));
          INSERT INTO rounds VALUES (1, 'Golfpark Moossee', 1765530000, 1, 0, 'way/1', '18 Loch');
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit', 0, 0, NULL);
          PRAGMA user_version = 12;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);

    final round = (await RoundRepository(old).loadFinishedRounds()).single;
    expect(round.fromTracker, isFalse);
    expect(round.holes.single.strokes, 5);
  });

  test(
    'Version 12 mit Tracker-Spalte (zwischendurch main installiert)',
    () async {
      final executor = NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL, "from_tracker" INTEGER NOT NULL DEFAULT 0 CHECK ("from_tracker" IN (0, 1)));
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL, "picked_up" INTEGER NOT NULL DEFAULT 0 CHECK ("picked_up" IN (0, 1)), "holed_out" INTEGER NOT NULL DEFAULT 0 CHECK ("holed_out" IN (0, 1)), "manual_strokes" INTEGER NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL, "start_with_map" INTEGER NOT NULL DEFAULT 0 CHECK ("start_with_map" IN (0, 1)), "aerial" INTEGER NOT NULL DEFAULT 0 CHECK ("aerial" IN (0, 1)), "nine_holes" INTEGER NOT NULL DEFAULT 0 CHECK ("nine_holes" IN (0, 1)), "animations" INTEGER NOT NULL DEFAULT 1 CHECK ("animations" IN (0, 1)));
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          CREATE TABLE "shots" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "from_lat" REAL NOT NULL, "from_lon" REAL NOT NULL, "to_lat" REAL NOT NULL, "to_lon" REAL NOT NULL, "club" TEXT NULL, "on_green" INTEGER NOT NULL CHECK ("on_green" IN (0, 1)), "drop_for" TEXT NULL, "drop_back" INTEGER NOT NULL DEFAULT 0 CHECK ("drop_back" IN (0, 1)));
          CREATE TABLE "custom_clubs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "meters" INTEGER NOT NULL);
          CREATE TABLE "bag_clubs" ("club_key" TEXT NOT NULL, "position" INTEGER NOT NULL, PRIMARY KEY ("club_key"));
          INSERT INTO rounds VALUES (1, 'Golfpark Moossee', 1765530000, 1, 0, 'way/1', '18 Loch', 1);
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit', 0, 0, NULL);
          PRAGMA user_version = 12;
        ''');
        },
      );
      final old = AppDatabase(executor);
      addTearDown(old.close);

      final round = (await RoundRepository(old).loadFinishedRounds()).single;
      expect(round.fromTracker, isTrue);
      expect(round.holes.single.strokes, 5);
    },
  );

  test('Kennzeichen "vom Tracker" bleibt gespeichert', () async {
    final round = sampleRound();
    await repo.saveFinishedRound(
      Round(
        courseName: round.courseName,
        date: round.date,
        holes: round.holes,
        fromTracker: true,
      ),
    );
    expect((await repo.loadFinishedRounds()).single.fromTracker, isTrue);
  });

  test(
    'aufgehoben, eingelocht und Scorecard-Stand bleiben gespeichert',
    () async {
      var round = sampleRound();
      round = round.updateHole(2, round.holes[2].pickUp());
      round = round.updateHole(
        3,
        round.holes[3]
            .addShot(
              const Shot(from: GeoPoint(47, 7.5), to: GeoPoint(47.001, 7.5)),
            )
            .holeOut(toGreen: 1, newPutts: 1),
      );
      await repo.saveFinishedRound(round);
      final loaded = (await repo.loadFinishedRounds()).single;
      expect(loaded.holes[2].pickedUp, isTrue);
      expect(loaded.holes[3].holedOut, isTrue);
      expect(loaded.holes[3].manualStrokes, round.holes[3].manualStrokes);
      expect(loaded.holes[3].strokes, 3);
    },
  );

  test('Migration von Version 5: Tabelle für Schläge kommt dazu', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL);
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          INSERT INTO rounds VALUES (1, 'Golfpark Moossee', 1765530000, 1, 0, 'way/1', '18 Loch');
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit');
          PRAGMA user_version = 5;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);
    final oldRepo = RoundRepository(old);

    final round = (await oldRepo.loadFinishedRounds()).single;
    expect(round.holes.single.shots, isEmpty);

    // Danach lassen sich Schläge speichern.
    final withShot = round.updateHole(
      0,
      round.holes.single.addShot(
        const Shot(from: GeoPoint(47, 7.5), to: GeoPoint(47.001, 7.5)),
      ),
    );
    await oldRepo.savePausedRound(withShot, 0);
    final paused = (await oldRepo.loadPausedRound())!.round;
    expect(paused.holes.single.shots, hasLength(1));
  });
}
