import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/penalty.dart';
import '../models/settings.dart';

// Diese Datei erzeugt `build_runner` aus den Tabellen unten.
// Neu erzeugen nach jeder Änderung: dart run build_runner build
part 'database.g.dart';

/// Eine Runde. Pausierte Runden haben `finished = false`.
///
/// Jede Klasse hier ist eine Tabelle, jeder Getter eine Spalte.
/// Drift erzeugt daraus SQL ("CREATE TABLE rounds ...") und Dart-Klassen.
/// `@DataClassName`: Ohne das hiesse die erzeugte Klasse `Round`, genau wie
/// unser eigenes Modell. "Row" macht klar: eine Zeile der Datenbank.
@DataClassName('RoundRow')
class Rounds extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get courseName => text()();
  DateTimeColumn get date => dateTime()();
  BoolColumn get finished => boolean()();

  /// Aktuelles Loch (ab 0), nur für pausierte Runden wichtig.
  IntColumn get currentHole => integer().withDefault(const Constant(0))();

  /// Auf welcher OSM-Anlage und welchem Platz gespielt wurde.
  /// null bei älteren Runden auf dem Demo-Platz.
  TextColumn get courseKey => text().nullable()();
  TextColumn get layoutName => text().nullable()();

  /// Auf dem ESP-Tracker gespielt und per Bluetooth übernommen.
  BoolColumn get fromTracker => boolean().withDefault(const Constant(false))();
}

/// Ein Loch einer Runde.
@DataClassName('HoleRow')
class Holes extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Verweis auf die Runde. `cascade`: Wird die Runde gelöscht,
  /// verschwinden ihre Löcher automatisch mit.
  IntColumn get roundId =>
      integer().references(Rounds, #id, onDelete: KeyAction.cascade)();
  IntColumn get number => integer()();
  IntColumn get par => integer()();
  IntColumn get lengthMeters => integer()();
  IntColumn get strokes => integer()();
  IntColumn get putts => integer()();

  /// Als Text gespeichert ("left", "hit", "right"). Text statt Zahl, damit
  /// ein späteres Umsortieren des Enums keine alten Daten verfälscht.
  TextColumn get fairway => textEnum<Fairway>().nullable()();

  /// Seit Version 12: aufgehoben, eingelocht ohne Kartenschlag aufs Grün,
  /// Schläge der Scorecard vor dem ersten Kartenschlag (siehe HoleScore).
  BoolColumn get pickedUp => boolean().withDefault(const Constant(false))();
  BoolColumn get holedOut => boolean().withDefault(const Constant(false))();
  IntColumn get manualStrokes => integer().nullable()();
}

/// Ein Strafschlag auf einem Loch.
@DataClassName('PenaltyRow')
/// Einzelne Schläge eines Lochs (von der Karte), in Reihenfolge.
class Shots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get holeId =>
      integer().references(Holes, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  RealColumn get fromLat => real()();
  RealColumn get fromLon => real()();
  RealColumn get toLat => real()();
  RealColumn get toLon => real()();

  /// Schlüssel des Schlägers ([Club.key]), z. B. "iron7" oder "custom:3".
  /// Früher textEnum; in SQLite ist beides einfach TEXT.
  TextColumn get club => text().nullable()();
  BoolColumn get onGreen => boolean()();

  /// Drop statt Schlag: Art der Strafe (seit Version 10). "drop" allein
  /// geht nicht als Name, DROP ist ein SQL-Befehl.
  TextColumn get dropFor => textEnum<PenaltyType>().nullable()();

  /// Drop an der alten Stelle (seit Version 10).
  BoolColumn get dropBack => boolean().withDefault(const Constant(false))();
}

/// Eigene Schläger mit selbst eingetragener Distanz.
class CustomClubs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get meters => integer()();
}

/// Schläger im Bag, in Reihenfolge. Leer = noch nie eingerichtet, dann
/// gilt der Standard-Bag.
class BagClubs extends Table {
  TextColumn get clubKey => text()();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {clubKey};
}

class Penalties extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get holeId =>
      integer().references(Holes, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => textEnum<PenaltyType>()();

  /// Reihenfolge der Strafschläge auf dem Loch.
  IntColumn get position => integer()();
}

/// Name und Handicap. Hat höchstens eine Zeile; fehlt sie, wurde das
/// Onboarding noch nicht abgeschlossen.
@DataClassName('ProfileRow')
class Profiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// null = noch kein Handicap.
  RealColumn get handicap => real().nullable()();
}

/// Einstellungen der App. Wie Profiles höchstens eine Zeile; fehlt sie,
/// gelten die Standardwerte aus [Settings].
@DataClassName('SettingsRow')
class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// "meters" oder "yards".
  TextColumn get distanceUnit => textEnum<DistanceUnit>()();

  /// Runde mit der Karte öffnen (seit Version 8).
  BoolColumn get startWithMap => boolean().withDefault(const Constant(false))();

  /// Luftbild statt gezeichneter Karte (seit Version 9).
  BoolColumn get aerial => boolean().withDefault(const Constant(false))();

  /// 9 Löcher vorwählen (seit Version 11).
  BoolColumn get nineHoles => boolean().withDefault(const Constant(false))();

  /// Animationen an (seit Version 11).
  BoolColumn get animations => boolean().withDefault(const Constant(true))();
}

/// Ein aus OpenStreetMap geladener Platz (eine Anlage), damit er nur
/// einmal aus dem Internet geholt werden muss und offline verfügbar ist.
@DataClassName('CourseRow')
class Courses extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// OSM-Umrisse, z. B. "way/164019638,way/335066640". Eindeutig:
  /// Jede Anlage gibt es nur einmal.
  TextColumn get osmKey => text().unique()();
  TextColumn get name => text()();

  /// Alle Details als JSON-Text (Löcher, Formen, Bäume …).
  ///
  /// Ein Textfeld statt vieler Tabellen: Die Kartendaten werden immer als
  /// Ganzes gelesen und nie einzeln durchsucht. So bleibt es einfach.
  TextColumn get data => text()();
  DateTimeColumn get fetchedAt => dateTime()();
}

@DriftDatabase(
  tables: [
    Rounds,
    Holes,
    Penalties,
    Shots,
    Profiles,
    AppSettings,
    Courses,
    CustomClubs,
    BagClubs,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// [executor] ist austauschbar: In der App eine Datei auf dem Gerät,
  /// in Tests eine Datenbank nur im Arbeitsspeicher.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'parlo'));

  /// "Alle Daten löschen": leert jede Tabelle (Profil, Runden, Plätze,
  /// Bag, Einstellungen …). Die Tabellen selbst bleiben, die App startet
  /// danach wie neu installiert. `allTables` kennt drift aus der Liste in
  /// @DriftDatabase, so wird eine künftige Tabelle nicht vergessen.
  ///
  /// Kinder (z. B. Löcher einer Runde) zuerst, wegen der Verweise
  /// zwischen den Tabellen: `allTables` steht in der Reihenfolge der
  /// Liste oben, also rückwärts löschen.
  Future<void> deleteEverything() => transaction(() async {
    for (final table in allTables.toList().reversed) {
      await delete(table).go();
    }
  });

  /// Version des Tabellen-Aufbaus. Ändern sich Tabellen später, wird sie
  /// erhöht und eine "Migration" beschrieben, die alte Daten umbaut.
  ///
  /// Version 1: Runden, Löcher, Strafschläge.
  /// Version 2: dazu die Tabelle Profiles (Name, Handicap).
  /// Version 3: dazu die Tabelle AppSettings (Meter/Yards).
  /// Version 4: dazu die Tabelle Courses (Plätze aus OpenStreetMap).
  /// Version 5: Runden merken sich Anlage und Platz (course_key, layout_name).
  /// …
  /// Version 12: Löcher können aufgehoben oder ohne Grün-Schlag
  /// eingelocht sein.
  /// Version 13: Runden können vom Tracker kommen.
  @override
  int get schemaVersion => 13;

  /// Gibt es die Spalte schon? (PRAGMA table_info listet alle Spalten.)
  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.read<String>('name') == column);
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // Neue Installation: alle Tabellen anlegen.
    onCreate: (m) => m.createAll(),
    // Update einer bestehenden Datenbank von Version [from] auf [to].
    // Jede Stufe einzeln, damit auch ein Sprung von 1 auf 5 klappt.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(profiles);
      }
      if (from < 3) {
        await m.createTable(appSettings);
      }
      if (from < 4) {
        await m.createTable(courses);
      }
      if (from < 5) {
        // Neue Spalten an eine bestehende Tabelle anhängen. Alte Zeilen
        // bekommen null, deshalb müssen die Spalten nullable sein.
        await m.addColumn(rounds, rounds.courseKey);
        await m.addColumn(rounds, rounds.layoutName);
      }
      if (from < 6) {
        await m.createTable(shots);
      }
      if (from < 7) {
        await m.createTable(customClubs);
        await m.createTable(bagClubs);
      }
      // Nur wenn die Tabelle schon da war: Bei einem Update von unter 3
      // hat createTable oben sie bereits mit der neuen Spalte angelegt
      // (createTable nimmt immer den heutigen Bauplan).
      if (from >= 3 && from < 8) {
        // Neue Spalte mit Standardwert: bestehende Zeilen bekommen false.
        await m.addColumn(appSettings, appSettings.startWithMap);
      }
      if (from >= 3 && from < 9) {
        await m.addColumn(appSettings, appSettings.aerial);
      }
      if (from >= 3 && from < 11) {
        await m.addColumn(appSettings, appSettings.nineHoles);
        await m.addColumn(appSettings, appSettings.animations);
      }
      // Die Tabelle holes gibt es seit Version 1, also immer anhängen.
      if (from < 12) {
        await m.addColumn(holes, holes.pickedUp);
        await m.addColumn(holes, holes.holedOut);
        await m.addColumn(holes, holes.manualStrokes);
      }
      // Die Tabelle rounds gibt es seit Version 1. Nur anlegen, wenn die
      // Spalte fehlt: Lief auf dem Gerät zwischendurch eine Version ohne
      // Tracker (main, Version 12), hat drift die Version auf 12 gesetzt,
      // die Spalte aber stehen lassen.
      if (from < 13 && !await _hasColumn('rounds', 'from_tracker')) {
        await m.addColumn(rounds, rounds.fromTracker);
      }
      // Die Tabelle shots gibt es seit Version 6.
      if (from >= 6 && from < 10) {
        await m.addColumn(shots, shots.dropFor);
        await m.addColumn(shots, shots.dropBack);
      }
    },
    beforeOpen: (details) async {
      // SQLite prüft Verweise (und löscht per cascade) nur, wenn man es
      // ausdrücklich einschaltet.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
