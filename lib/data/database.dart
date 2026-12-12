import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/penalty.dart';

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
}

/// Ein Strafschlag auf einem Loch.
@DataClassName('PenaltyRow')
class Penalties extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get holeId =>
      integer().references(Holes, #id, onDelete: KeyAction.cascade)();
  TextColumn get type => textEnum<PenaltyType>()();

  /// Reihenfolge der Strafschläge auf dem Loch.
  IntColumn get position => integer()();
}

@DriftDatabase(tables: [Rounds, Holes, Penalties])
class AppDatabase extends _$AppDatabase {
  /// [executor] ist austauschbar: In der App eine Datei auf dem Gerät,
  /// in Tests eine Datenbank nur im Arbeitsspeicher.
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'parlo'));

  /// Version des Tabellen-Aufbaus. Ändern sich Tabellen später, wird sie
  /// erhöht und eine "Migration" beschrieben, die alte Daten umbaut.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // SQLite prüft Verweise (und löscht per cascade) nur, wenn man es
      // ausdrücklich einschaltet.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
