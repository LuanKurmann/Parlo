import 'package:drift/drift.dart';

import '../models/club.dart';
import 'database.dart';

/// Eigene Schläger und Bag in der Datenbank.
class ClubRepository {
  ClubRepository(this._db);

  final AppDatabase _db;

  /// Alle eigenen Schläger, in der Reihenfolge, in der sie angelegt wurden.
  Future<List<Club>> loadCustom() async {
    final rows = await (_db.select(
      _db.customClubs,
    )..orderBy([(c) => OrderingTerm.asc(c.id)])).get();
    return [
      for (final r in rows)
        Club.custom(id: r.id, name: r.name, meters: r.meters),
    ];
  }

  /// Legt einen eigenen Schläger an und gibt ihn zurück.
  Future<Club> addCustom(String name, int meters) async {
    final id = await _db
        .into(_db.customClubs)
        .insert(CustomClubsCompanion.insert(name: name, meters: meters));
    return Club.custom(id: id, name: name, meters: meters);
  }

  /// Löscht einen eigenen Schläger (und nimmt ihn aus dem Bag). Alte
  /// Schläge behalten den Schlüssel und zeigen "Gelöschter Schläger".
  Future<void> deleteCustom(Club club) async {
    final id = club.customId;
    if (id == null) return;
    await _db.transaction(() async {
      await (_db.delete(_db.customClubs)..where((c) => c.id.equals(id))).go();
      await (_db.delete(
        _db.bagClubs,
      )..where((b) => b.clubKey.equals(club.key))).go();
    });
  }

  /// Schläger im Bag. Noch nie eingerichtet: alle Standard-Schläger.
  Future<List<Club>> loadBag() async {
    final rows = await (_db.select(
      _db.bagClubs,
    )..orderBy([(b) => OrderingTerm.asc(b.position)])).get();
    if (rows.isEmpty) return Club.standard;
    final resolve = await clubResolver(_db);
    return [
      for (final r in rows)
        // Unbekannte Schlüssel (gelöscht) gehören nicht mehr ins Bag.
        if (resolve(r.clubKey) case final c when c.exists) c,
    ];
  }

  /// Speichert das Bag (ersetzt das alte ganz).
  Future<void> saveBag(List<Club> bag) => _db.transaction(() async {
    await _db.delete(_db.bagClubs).go();
    for (final (i, club) in bag.indexed) {
      await _db
          .into(_db.bagClubs)
          .insert(BagClubsCompanion.insert(clubKey: club.key, position: i));
    }
  });
}

/// Liefert eine Funktion, die gespeicherte Schlüssel in Schläger
/// übersetzt. Lädt die eigenen Schläger einmal, statt pro Schlag.
Future<Club Function(String key)> clubResolver(AppDatabase db) async {
  final custom = {
    for (final r in await db.select(db.customClubs).get())
      for (final c in [Club.custom(id: r.id, name: r.name, meters: r.meters)])
        c.key: c,
  };
  return (key) => Club.standardByKey(key) ?? custom[key] ?? Club.unknown(key);
}
