import 'package:drift/drift.dart';

import '../models/hole_score.dart';
import '../models/geo_point.dart';
import '../models/penalty.dart';
import '../models/shot.dart';
import 'club_repository.dart';
import '../models/round.dart';
import 'database.dart';

/// Eine pausierte Runde und auf welchem Loch sie steht (ab 0).
typedef PausedRound = ({Round round, int holeIndex});

/// Speichert und lädt Runden.
///
/// Das "Repository" ist die einzige Stelle, die die Datenbank kennt.
/// Die Bildschirme arbeiten nur mit unseren Modellen (`Round`, `HoleScore`).
/// Würden wir die Datenbank wechseln, müsste sich nur diese Klasse ändern.
///
/// Alle Methoden sind `async`: Lesen und Schreiben dauert, und die App soll
/// in der Zeit nicht einfrieren. Ergebnisse kommen als `Future` zurück.
class RoundRepository {
  RoundRepository(this._db);

  final AppDatabase _db;

  /// Alle fertigen Runden, neueste zuerst.
  Future<List<Round>> loadFinishedRounds() async {
    final rows =
        await (_db.select(_db.rounds)
              ..where((r) => r.finished.equals(true))
              ..orderBy([
                (r) => OrderingTerm.desc(r.date),
                (r) => OrderingTerm.desc(r.id),
              ]))
            .get();
    return _toRounds(rows);
  }

  /// Die pausierte Runde, oder null, wenn es keine gibt.
  Future<PausedRound?> loadPausedRound() async {
    final row = await (_db.select(
      _db.rounds,
    )..where((r) => r.finished.equals(false))).getSingleOrNull();
    if (row == null) return null;

    final rounds = await _toRounds([row]);
    return (round: rounds.single, holeIndex: row.currentHole);
  }

  /// Speichert die pausierte Runde. Eine ältere pausierte Runde wird
  /// ersetzt, es gibt immer höchstens eine.
  Future<void> savePausedRound(Round round, int holeIndex) {
    // transaction: Entweder klappen alle Schritte oder keiner. Stürzt die App
    // mittendrin ab, bleibt keine halbe Runde in der Datenbank zurück.
    return _db.transaction(() async {
      await _deletePausedRound();
      await _insertRound(round, finished: false, currentHole: holeIndex);
    });
  }

  Future<void> clearPausedRound() => _deletePausedRound();

  /// Speichert eine fertige Runde und entfernt die pausierte.
  Future<void> saveFinishedRound(Round round) {
    return _db.transaction(() async {
      await _deletePausedRound();
      await _insertRound(round, finished: true);
    });
  }

  Future<void> _deletePausedRound() {
    // Löcher und Strafschläge verschwinden per "cascade" automatisch mit.
    return (_db.delete(
      _db.rounds,
    )..where((r) => r.finished.equals(false))).go();
  }

  Future<void> _insertRound(
    Round round, {
    required bool finished,
    int currentHole = 0,
  }) async {
    // insert gibt die neue id zurück. Die brauchen wir für die Löcher.
    final roundId = await _db
        .into(_db.rounds)
        .insert(
          RoundsCompanion.insert(
            courseName: round.courseName,
            date: round.date,
            finished: finished,
            currentHole: Value(currentHole),
            courseKey: Value(round.courseKey),
            layoutName: Value(round.layoutName),
            fromTracker: Value(round.fromTracker),
          ),
        );

    for (final hole in round.holes) {
      final holeId = await _db
          .into(_db.holes)
          .insert(
            HolesCompanion.insert(
              roundId: roundId,
              number: hole.number,
              par: hole.par,
              lengthMeters: hole.lengthMeters,
              strokes: hole.strokes,
              putts: hole.putts,
              fairway: Value(hole.fairway),
              pickedUp: Value(hole.pickedUp),
              holedOut: Value(hole.holedOut),
              manualStrokes: Value(hole.manualStrokes),
            ),
          );

      for (final (position, type) in hole.penalties.indexed) {
        await _db
            .into(_db.penalties)
            .insert(
              PenaltiesCompanion.insert(
                holeId: holeId,
                type: type,
                position: position,
              ),
            );
      }

      for (final (position, shot) in hole.shots.indexed) {
        await _db
            .into(_db.shots)
            .insert(
              ShotsCompanion.insert(
                holeId: holeId,
                position: position,
                fromLat: shot.from.lat,
                fromLon: shot.from.lon,
                toLat: shot.to.lat,
                toLon: shot.to.lon,
                club: Value(shot.club?.key),
                onGreen: shot.onGreen,
                dropFor: Value(shot.drop),
                dropBack: Value(shot.back),
              ),
            );
      }
    }
  }

  /// Baut aus Datenbank-Zeilen wieder unsere Modelle zusammen.
  ///
  /// Statt pro Runde und pro Loch einzeln zu fragen (das wären sehr viele
  /// Abfragen), holen wir alle Löcher und alle Strafschläge auf einmal und
  /// sortieren sie danach in Dart zu.
  Future<List<Round>> _toRounds(List<RoundRow> rows) async {
    if (rows.isEmpty) return [];

    final roundIds = rows.map((r) => r.id);
    final holeRows =
        await (_db.select(_db.holes)
              ..where((h) => h.roundId.isIn(roundIds))
              ..orderBy([(h) => OrderingTerm.asc(h.number)]))
            .get();

    final holeIds = holeRows.map((h) => h.id);
    final penaltyRows =
        await (_db.select(_db.penalties)
              ..where((p) => p.holeId.isIn(holeIds))
              ..orderBy([(p) => OrderingTerm.asc(p.position)]))
            .get();

    // Map: Schlüssel -> Liste. `??=` legt die Liste an, falls es sie
    // noch nicht gibt.
    final penaltiesByHole = <int, List<PenaltyType>>{};
    for (final p in penaltyRows) {
      (penaltiesByHole[p.holeId] ??= []).add(p.type);
    }

    final shotRows =
        await (_db.select(_db.shots)
              ..where((s) => s.holeId.isIn(holeIds))
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    final resolveClub = await clubResolver(_db);
    final shotsByHole = <int, List<Shot>>{};
    for (final s in shotRows) {
      (shotsByHole[s.holeId] ??= []).add(
        Shot(
          from: GeoPoint(s.fromLat, s.fromLon),
          to: GeoPoint(s.toLat, s.toLon),
          club: switch (s.club) {
            final key? => resolveClub(key),
            null => null,
          },
          onGreen: s.onGreen,
          drop: s.dropFor,
          back: s.dropBack,
        ),
      );
    }

    final holesByRound = <int, List<HoleScore>>{};
    for (final h in holeRows) {
      (holesByRound[h.roundId] ??= []).add(
        HoleScore(
          number: h.number,
          par: h.par,
          lengthMeters: h.lengthMeters,
          strokes: h.strokes,
          putts: h.putts,
          fairway: h.fairway,
          penalties: penaltiesByHole[h.id] ?? const [],
          shots: shotsByHole[h.id] ?? const [],
          pickedUp: h.pickedUp,
          holedOut: h.holedOut,
          manualStrokes: h.manualStrokes,
        ),
      );
    }

    return [
      for (final r in rows)
        Round(
          courseName: r.courseName,
          courseKey: r.courseKey,
          layoutName: r.layoutName,
          fromTracker: r.fromTracker,
          date: r.date,
          holes: holesByRound[r.id] ?? const [],
        ),
    ];
  }
}
