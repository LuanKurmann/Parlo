import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/club_repository.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/shot.dart';

void main() {
  late AppDatabase db;
  late ClubRepository clubs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clubs = ClubRepository(db);
  });
  tearDown(() => db.close());

  test('ohne Einrichtung: Standard-Bag', () async {
    expect(await clubs.loadBag(), Club.standard);
    expect(await clubs.loadCustom(), isEmpty);
  });

  test('eigener Schläger und Bag speichern', () async {
    final wood5 = await clubs.addCustom('Holz 5', 180);
    expect(wood5.isCustom, isTrue);
    expect(wood5.label, 'Holz 5');
    expect(wood5.defaultMeters, 180);

    await clubs.saveBag([Club.driver, wood5, Club.iron7]);
    final bag = await clubs.loadBag();
    expect(bag, [Club.driver, wood5, Club.iron7]);
    expect(bag[1].label, 'Holz 5'); // aus der Datenbank, nicht nur der Key
    expect(await clubs.loadCustom(), [wood5]);
  });

  test(
    'Löschen: raus aus dem Bag, alte Schläge zeigen ihn als gelöscht',
    () async {
      final wood5 = await clubs.addCustom('Holz 5', 180);
      await clubs.saveBag([Club.driver, wood5]);

      final rounds = RoundRepository(db);
      var round = DemoCourse.newRound(date: DateTime(2026, 12, 12, 9));
      round = round.updateHole(
        0,
        round.holes[0].addShot(
          Shot(
            from: const GeoPoint(47, 7.5),
            to: const GeoPoint(47.001, 7.5),
            club: wood5,
          ),
        ),
      );
      await rounds.savePausedRound(round, 0);
      expect(
        (await rounds.loadPausedRound())!
            .round
            .holes[0]
            .shots
            .single
            .club!
            .label,
        'Holz 5',
      );

      await clubs.deleteCustom(wood5);
      expect(await clubs.loadBag(), [Club.driver]);
      expect(await clubs.loadCustom(), isEmpty);
      final club =
          (await rounds.loadPausedRound())!.round.holes[0].shots.single.club!;
      expect(club.label, 'Gelöschter Schläger');
      expect(club.exists, isFalse);
    },
  );

  test('Migration von Version 6: Tabellen für Bag kommen dazu', () async {
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "shots" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "from_lat" REAL NOT NULL, "from_lon" REAL NOT NULL, "to_lat" REAL NOT NULL, "to_lon" REAL NOT NULL, "club" TEXT NULL, "on_green" INTEGER NOT NULL CHECK ("on_green" IN (0, 1)));
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL);
          CREATE TABLE "courses" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "osm_key" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "data" TEXT NOT NULL, "fetched_at" INTEGER NOT NULL);
          INSERT INTO rounds VALUES (1, 'Golfpark Moossee', 1765530000, 1, 0, 'way/1', '18 Loch');
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit');
          INSERT INTO shots VALUES (1, 1, 0, 47.0, 7.5, 47.002, 7.5, 'iron7', 0);
          PRAGMA user_version = 6;
        ''');
      },
    );
    final old = AppDatabase(executor);
    addTearDown(old.close);

    // Alter Schlag mit Enum-Namen wird als Standard-Schläger erkannt.
    final round = (await RoundRepository(old).loadFinishedRounds()).single;
    expect(round.holes.single.shots.single.club, Club.iron7);
    expect(round.holes.single.shots.single.club!.label, 'Eisen 7');

    final oldClubs = ClubRepository(old);
    expect(await oldClubs.loadBag(), Club.standard);
    await oldClubs.addCustom('Driving Iron', 190);
    expect(await oldClubs.loadCustom(), hasLength(1));
  });
}
