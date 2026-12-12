import 'package:drift/drift.dart' show Value;

import '../models/settings.dart';
import 'database.dart';

/// Speichert und lädt die Einstellungen.
///
/// Wie bei [ProfileRepository] gibt es höchstens eine Zeile.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// Die gespeicherten Einstellungen, oder die Standardwerte, wenn noch
  /// nie etwas geändert wurde.
  Future<Settings> load() async {
    final row = await _db.select(_db.appSettings).getSingleOrNull();
    if (row == null) return const Settings();
    return Settings(
      distanceUnit: row.distanceUnit,
      startWithMap: row.startWithMap,
      aerial: row.aerial,
      nineHoles: row.nineHoles,
      animations: row.animations,
    );
  }

  /// Ersetzt die gespeicherten Einstellungen.
  Future<void> save(Settings settings) => _db.transaction(() async {
    await _db.delete(_db.appSettings).go();
    await _db
        .into(_db.appSettings)
        .insert(
          AppSettingsCompanion.insert(
            distanceUnit: settings.distanceUnit,
            startWithMap: Value(settings.startWithMap),
            aerial: Value(settings.aerial),
            nineHoles: Value(settings.nineHoles),
            animations: Value(settings.animations),
          ),
        );
  });
}
