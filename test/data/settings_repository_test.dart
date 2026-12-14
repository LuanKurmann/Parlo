import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/profile_repository.dart';
import 'package:parlo/data/settings_repository.dart';
import 'package:parlo/models/settings.dart';

void main() {
  group('SettingsRepository', () {
    late AppDatabase db;
    late SettingsRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = SettingsRepository(db);
    });
    tearDown(() => db.close());

    test('ohne Speichern: Standardwerte (Meter)', () async {
      expect((await repo.load()).distanceUnit, DistanceUnit.meters);
    });

    test('speichert Yards und ersetzt beim nächsten Speichern', () async {
      await repo.save(const Settings(distanceUnit: DistanceUnit.yards));
      expect((await repo.load()).distanceUnit, DistanceUnit.yards);

      await repo.save(const Settings());
      expect((await repo.load()).distanceUnit, DistanceUnit.meters);
    });

    test('merkt sich die Kartenansicht', () async {
      expect((await repo.load()).startWithMap, isFalse);
      await repo.save(const Settings(startWithMap: true));
      final loaded = await repo.load();
      expect(loaded.startWithMap, isTrue);
      await repo.save(loaded.copyWith(aerial: true));
      final again = await repo.load();
      expect((again.aerial, again.startWithMap), (true, true));
      expect((again.nineHoles, again.animations), (false, true));
      await repo.save(again.copyWith(nineHoles: true, animations: false));
      final last = await repo.load();
      expect((last.nineHoles, last.animations), (true, false));
      expect(loaded.distanceUnit, DistanceUnit.meters);
    });
  });

  test('Migration von Version 2 behält das Profil', () async {
    // Datenbank wie Version 2 sie angelegt hat: dazu die Tabelle profiles.
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          CREATE TABLE "profiles" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "name" TEXT NOT NULL, "handicap" REAL NULL);
          INSERT INTO profiles VALUES (1, 'Luan', 27.4);
          PRAGMA user_version = 2;
        ''');
      },
    );
    final db = AppDatabase(executor);
    addTearDown(db.close);

    // Öffnen löst die Migration auf Version 3 aus.
    final profile = await ProfileRepository(db).load();
    expect(profile!.name, 'Luan');

    final settings = SettingsRepository(db);
    expect((await settings.load()).distanceUnit, DistanceUnit.meters);
    await settings.save(const Settings(distanceUnit: DistanceUnit.yards));
    expect((await settings.load()).distanceUnit, DistanceUnit.yards);
  });

  test(
    'Migration von Version 7: Einheit bleibt, Ansicht = Scorecard',
    () async {
      final executor = NativeDatabase.memory(
        setup: (raw) {
          raw.execute('''
          CREATE TABLE "app_settings" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "distance_unit" TEXT NOT NULL);
          INSERT INTO app_settings VALUES (1, 'yards');
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0, "course_key" TEXT NULL, "layout_name" TEXT NULL);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "shots" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL, "position" INTEGER NOT NULL, "from_lat" REAL NOT NULL, "from_lon" REAL NOT NULL, "to_lat" REAL NOT NULL, "to_lon" REAL NOT NULL, "club" TEXT NULL, "on_green" INTEGER NOT NULL CHECK ("on_green" IN (0, 1)));
          PRAGMA user_version = 7;
        ''');
        },
      );
      final db = AppDatabase(executor);
      addTearDown(db.close);

      final settings = await SettingsRepository(db).load();
      expect(settings.distanceUnit, DistanceUnit.yards);
      expect(settings.startWithMap, isFalse);
      expect(settings.aerial, isFalse);
      expect(settings.nineHoles, isFalse);
      expect(settings.animations, isTrue);
    },
  );
}
