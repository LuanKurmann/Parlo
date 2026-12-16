import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/profile_repository.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/models/profile.dart';

void main() {
  group('ProfileRepository', () {
    late AppDatabase db;
    late ProfileRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = ProfileRepository(db);
    });
    tearDown(() => db.close());

    test('ohne Onboarding: kein Profil', () async {
      expect(await repo.load(), isNull);
    });

    test('speichert Name und Handicap', () async {
      await repo.save(const Profile(name: '  Luan ', handicap: 27.4));

      final profile = await repo.load();
      expect(profile!.name, 'Luan'); // Leerzeichen entfernt
      expect(profile.handicap, 27.4);
    });

    test('Speichern ersetzt das alte Profil', () async {
      await repo.save(const Profile(name: 'A', handicap: 30));
      await repo.save(const Profile(name: 'B'));

      final profile = await repo.load();
      expect(profile!.name, 'B');
      expect(profile.handicap, isNull);
    });
  });

  test('Migration von Version 1 behält die Runden', () async {
    // Datenbank genau so, wie Version 1 der App sie angelegt hat
    // (Aufbau aus der echten Datei im Simulator kopiert), mit einer Runde.
    final executor = NativeDatabase.memory(
      setup: (raw) {
        raw.execute('''
          CREATE TABLE "rounds" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "course_name" TEXT NOT NULL, "date" INTEGER NOT NULL, "finished" INTEGER NOT NULL CHECK ("finished" IN (0, 1)), "current_hole" INTEGER NOT NULL DEFAULT 0);
          CREATE TABLE "holes" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "round_id" INTEGER NOT NULL REFERENCES rounds (id) ON DELETE CASCADE, "number" INTEGER NOT NULL, "par" INTEGER NOT NULL, "length_meters" INTEGER NOT NULL, "strokes" INTEGER NOT NULL, "putts" INTEGER NOT NULL, "fairway" TEXT NULL);
          CREATE TABLE "penalties" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "hole_id" INTEGER NOT NULL REFERENCES holes (id) ON DELETE CASCADE, "type" TEXT NOT NULL, "position" INTEGER NOT NULL);
          INSERT INTO rounds VALUES (1, 'Altplatz', 1765530000, 1, 0);
          INSERT INTO holes VALUES (1, 1, 1, 4, 342, 5, 2, 'hit');
          PRAGMA user_version = 1;
        ''');
      },
    );
    final db = AppDatabase(executor);
    addTearDown(db.close);

    // Öffnen löst die Migration auf Version 2 aus.
    final rounds = await RoundRepository(db).loadFinishedRounds();
    expect(rounds.single.courseName, 'Altplatz');
    expect(rounds.single.holes.single.strokes, 5);

    // Die neue Tabelle ist da und benutzbar.
    final profiles = ProfileRepository(db);
    expect(await profiles.load(), isNull);
    await profiles.save(const Profile(name: 'Luan'));
    expect((await profiles.load())!.name, 'Luan');
  });

  group('Profile', () {
    test('Handicap-Schritte ohne Rundungsfehler', () {
      var h = 27.0;
      for (var i = 0; i < 4; i++) {
        h = Profile.stepHandicap(h, 1);
      }
      expect(h, 27.4); // nicht 27.400000000000002
    });

    // Plus-Handicap (besser als 0) wird als negative Zahl gespeichert.
    test('Handicap bleibt zwischen +10 und 54', () {
      expect(Profile.stepHandicap(0.0, -1), -0.1);
      expect(Profile.stepHandicap(-10.0, -1), -10.0);
      expect(Profile.stepHandicap(54.0, 1), 54.0);
    });

    test('Anzeige', () {
      expect(const Profile(handicap: 27.4).handicapText, 'Handicap 27.4');
      expect(const Profile(handicap: 18).handicapText, 'Handicap 18.0');
      expect(const Profile().handicapText, 'Kein Handicap');
    });

    test('Vorname für die Begrüssung', () {
      expect(
        const Profile(name: 'Maximilian-Alexander von Wattenwyl').firstName,
        'Maximilian-Alexander',
      );
      expect(const Profile(name: 'Anna').firstName, 'Anna');
      expect(const Profile().firstName, '');
    });

    test('Plus-Handicap mit Pluszeichen wie im WHS', () {
      expect(Profile.formatHandicap(-2.4), '+2.4');
      expect(Profile.formatHandicap(0), '0.0');
      expect(Profile.formatHandicap(12.5), '12.5');
      expect(const Profile(handicap: -0.1).handicapText, 'Handicap +0.1');
    });
  });
}
