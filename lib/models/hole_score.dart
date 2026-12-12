import 'dart:math';

import 'penalty.dart';
import 'shot.dart';

/// Das Ergebnis auf einem Loch.
///
/// Die Klasse ist "immutable" (unveränderlich): alle Felder sind `final`.
/// Statt ein Loch zu ändern, liefert jede Methode ein neues Objekt zurück.
/// Das passt gut zu Flutter: Die Oberfläche merkt so zuverlässig, dass sich
/// etwas geändert hat.
class HoleScore {
  const HoleScore({
    required this.number,
    required this.par,
    required this.lengthMeters,
    required this.strokes,
    required this.putts,
    this.fairway,
    this.penalties = const [],
    this.shots = const [],
  });

  /// Startwerte wie im Prototyp: Schläge = Par, 2 Putts, Fairway getroffen.
  factory HoleScore.start({
    required int number,
    required int par,
    required int lengthMeters,
  }) {
    return HoleScore(
      number: number,
      par: par,
      lengthMeters: lengthMeters,
      strokes: par,
      putts: 2,
      fairway: par > 3 ? Fairway.hit : null,
    );
  }

  static const minStrokes = 1;
  static const maxStrokes = 15;

  final int number;
  final int par;
  final int lengthMeters;

  /// Alle Schläge auf diesem Loch, Strafschläge eingerechnet.
  final int strokes;
  final int putts;

  /// `null` bei Par 3, weil es dort kein Fairway gibt.
  final Fairway? fairway;
  final List<PenaltyType> penalties;

  /// Auf der Karte erfasste Schläge (ohne Putts). Leer, wenn nur die
  /// Scorecard benutzt wurde.
  final List<Shot> shots;

  bool get hasFairway => par > 3;

  int get penaltyStrokes => penalties.fold(0, (sum, p) => sum + p.strokes);

  /// Negativ = unter Par (gut), positiv = über Par.
  int get toPar => strokes - par;

  String get scoreName => switch (toPar) {
    <= -2 => 'Eagle',
    -1 => 'Birdie',
    0 => 'Par',
    1 => 'Bogey',
    2 => 'Doppelbogey',
    final d => '+$d',
  };

  HoleScore addStroke() => _copy(strokes: min(maxStrokes, strokes + 1));

  /// Weniger Schläge. Putts werden mitgekürzt, damit es nie mehr Putts als
  /// Schläge minus eins gibt (der erste Schlag ist nie ein Putt).
  HoleScore removeStroke() {
    final newStrokes = max(minStrokes, strokes - 1);
    return _copy(strokes: newStrokes, putts: min(putts, newStrokes - 1));
  }

  HoleScore addPutt() => _copy(putts: min(strokes - 1, putts + 1));

  HoleScore removePutt() => _copy(putts: max(0, putts - 1));

  HoleScore setFairway(Fairway value) =>
      hasFairway ? _copy(fairway: value) : this;

  /// Strafschlag hinzufügen. Erhöht auch die Schläge, ausser das Maximum
  /// wäre überschritten; dann passiert nichts.
  HoleScore addPenalty(PenaltyType type) {
    if (strokes + type.strokes > maxStrokes) return this;
    return _copy(
      strokes: strokes + type.strokes,
      penalties: [...penalties, type],
    );
  }

  HoleScore removePenalty(int index) {
    if (index < 0 || index >= penalties.length) return this;
    final removed = penalties[index];
    final newStrokes = max(minStrokes, strokes - removed.strokes);
    return _copy(
      strokes: newStrokes,
      putts: min(putts, newStrokes - 1),
      penalties: [...penalties]..removeAt(index),
    );
  }

  /// Putts ändern, wenn der Ball laut Karte auf dem Grün liegt: Die
  /// Schläge folgen mit (Schläge auf der Karte + Strafen + Putts).
  /// 0 Putts = eingelocht von ausserhalb. Ohne Ball auf dem Grün wie
  /// [addPutt] bzw. [removePutt].
  HoleScore changeGreenPutts(int delta) {
    final last = lastShot;
    if (last == null || !last.onGreen) {
      return delta > 0 ? addPutt() : removePutt();
    }
    final newPutts = max(0, putts + delta);
    final newStrokes = playedShots + penaltyStrokes + newPutts;
    if (newPutts == putts || newStrokes > maxStrokes) return this;
    return _copy(strokes: newStrokes, putts: newPutts);
  }

  /// Läuft das Loch noch? Schläge erfasst, aber der Ball ist noch nicht
  /// auf dem Grün. Dann ist [strokes] ein Zwischenstand, kein Ergebnis.
  bool get inPlay => shots.isNotEmpty && !shots.last.onGreen;

  /// Wo der Ball gerade liegt: Ende des letzten Schlags. null = noch auf
  /// dem Abschlag.
  Shot? get lastShot => shots.isEmpty ? null : shots.last;

  /// Gespielte Schläge auf der Karte, ohne Drops.
  int get playedShots => _played(shots);

  static int _played(List<Shot> list) => list.where((s) => !s.isDrop).length;

  /// Schlag (oder Drop) erfassen. Der Schlagzähler folgt automatisch,
  /// siehe [_withShots].
  HoleScore addShot(Shot shot) => _withShots([...shots, shot]);

  /// Letzten Eintrag rückgängig machen. Bei einem Drop verschwindet auch
  /// die Strafe dazu (die letzte dieser Art), wie im Prototyp.
  HoleScore removeLastShot() {
    if (shots.isEmpty) return this;
    final rest = shots.sublist(0, shots.length - 1);
    final drop = shots.last.drop;
    final base = drop == null
        ? this
        : removePenalty(penalties.lastIndexOf(drop));
    return base._withShots(rest);
  }

  /// Setzt die Schläge passend zu [list] (Drops zählen nicht):
  /// - keine Schläge: Startwert (Par) plus Strafschläge,
  /// - Ball noch nicht auf dem Grün: Schläge plus Strafschläge,
  /// - Ball auf dem Grün: zusätzlich die Putts.
  ///
  /// Die Putts bleiben unterwegs unangetastet (Vorgabe 2), damit sie beim
  /// Erreichen des Grüns noch stimmen.
  HoleScore _withShots(List<Shot> list) {
    final onGreen = list.isNotEmpty && list.last.onGreen;
    final count = _played(list);
    final played = count == 0 ? par : count + (onGreen ? putts : 0);
    final newStrokes = (played + penaltyStrokes).clamp(minStrokes, maxStrokes);
    return _copy(
      strokes: newStrokes,
      putts: onGreen ? min(putts, newStrokes - 1) : putts,
      shots: list,
    );
  }

  HoleScore _copy({
    int? strokes,
    int? putts,
    Fairway? fairway,
    List<PenaltyType>? penalties,
    List<Shot>? shots,
  }) {
    return HoleScore(
      number: number,
      par: par,
      lengthMeters: lengthMeters,
      strokes: strokes ?? this.strokes,
      putts: putts ?? this.putts,
      fairway: fairway ?? this.fairway,
      penalties: penalties ?? this.penalties,
      shots: shots ?? this.shots,
    );
  }
}
