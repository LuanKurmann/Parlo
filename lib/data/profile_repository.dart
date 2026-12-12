import 'package:drift/drift.dart';

import '../models/profile.dart';
import 'database.dart';

/// Speichert und lädt das Profil (Name, Handicap).
///
/// Wie [RoundRepository]: Nur diese Klasse kennt die Tabelle,
/// die Bildschirme arbeiten mit dem Modell [Profile].
class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;

  /// Das Profil, oder null, wenn das Onboarding noch nicht fertig ist.
  Future<Profile?> load() async {
    final row = await _db.select(_db.profiles).getSingleOrNull();
    if (row == null) return null;
    return Profile(name: row.name, handicap: row.handicap);
  }

  /// Ersetzt das gespeicherte Profil (es gibt immer höchstens eins).
  Future<void> save(Profile profile) => _db.transaction(() async {
    await _db.delete(_db.profiles).go();
    await _db
        .into(_db.profiles)
        .insert(
          ProfilesCompanion.insert(
            name: profile.name.trim(),
            handicap: Value(profile.handicap),
          ),
        );
  });
}
