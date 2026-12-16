import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/club_repository.dart';
import 'package:parlo/data/course_repository.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/demo_course.dart';
import 'package:parlo/data/profile_repository.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/data/settings_repository.dart';
import 'package:parlo/models/club.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/profile.dart';
import 'package:parlo/models/settings.dart';

void main() {
  test('Alle Daten löschen leert jede Tabelle', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    // Von allem etwas speichern.
    await ProfileRepository(db).save(const Profile(name: 'Anna'));
    await SettingsRepository(db).save(const Settings(aerial: true));
    final rounds = RoundRepository(db);
    await rounds.saveFinishedRound(DemoCourse.newRound());
    await rounds.savePausedRound(DemoCourse.newRound(), 2);
    final clubs = ClubRepository(db);
    final own = await clubs.addCustom('Hybrid 4', 170);
    await clubs.saveBag([Club.standard.first, own]);
    await CourseRepository(db).save([
      'way/1',
    ], const CourseDetails(name: 'Testplatz', layouts: [], features: []));

    Future<int> rows() async {
      var count = 0;
      for (final table in db.allTables) {
        count += (await db.select(table).get()).length;
      }
      return count;
    }

    expect(await rows(), greaterThan(0));
    await db.deleteEverything();
    expect(await rows(), 0);
    // Danach wie neu: kein Profil, Standard-Einstellungen.
    expect(await ProfileRepository(db).load(), isNull);
    expect((await SettingsRepository(db).load()).aerial, isFalse);
  });

  // SQLite gibt gelöschte Zeilen nur frei, die Bytes bleiben in der Datei.
  // Über ein Backup könnte der Name so das Gerät doch noch verlassen.
  test('Alle Daten löschen lässt keine Reste in der Datei', () async {
    final dir = await Directory.systemTemp.createTemp('parlo_delete');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/parlo.sqlite');
    final db = AppDatabase(NativeDatabase(file));
    // Der Name kommt zweimal vor (alte Version beim Überschreiben).
    await ProfileRepository(db).save(const Profile(name: 'Geheimname'));
    await ProfileRepository(db).save(const Profile(name: 'Geheimname2'));
    await db.deleteEverything();
    await db.close();

    final bytes = await file.readAsBytes();
    final text = latin1.decode(bytes);
    expect(text, isNot(contains('Geheimname')));
  });
}
