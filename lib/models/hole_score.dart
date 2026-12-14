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
    this.pickedUp = false,
    this.holedOut = false,
    this.manualStrokes,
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

  /// Aufgehoben: Ball nicht fertig gespielt. Zählt nicht für XP, Abzeichen
  /// und Statistik; im Total steht Par + 2 (Doppelbogey, so wie es auch die
  /// Handicap-Regeln als Höchstwert vorsehen).
  final bool pickedUp;

  /// Fertig, obwohl der letzte Kartenschlag nicht auf dem Grün endete:
  /// Die restlichen Schläge wurden beim Verlassen des Lochs nachgetragen.
  final bool holedOut;

  /// Schläge ohne Strafen, wie sie vor dem ersten Kartenschlag auf der
  /// Scorecard standen. Wird der letzte Kartenschlag rückgängig gemacht,
  /// kommt dieser Wert zurück statt Par. null = noch kein Kartenschlag.
  final int? manualStrokes;

  bool get hasFairway => par > 3;

  /// Fairway erfasst? Runden vom Tracker kennen es nicht (fairway null):
  /// Die Löcher zählen dann nicht für die Fairway-Quote.
  bool get fairwayRecorded => hasFairway && fairway != null;

  int get penaltyStrokes => penalties.fold(0, (sum, p) => sum + p.strokes);

  /// Negativ = unter Par (gut), positiv = über Par.
  int get toPar => strokes - par;

  String get scoreName => pickedUp
      ? 'Aufgehoben'
      : strokes == 1
      ? 'Hole-in-one'
      : switch (toPar) {
          <= -3 => 'Albatros',
          -2 => 'Eagle',
          -1 => 'Birdie',
          0 => 'Par',
          1 => 'Bogey',
          2 => 'Doppelbogey',
          final d => '+$d',
        };

  /// So viele Schläge sind durch Karte, Strafen und Putts sicher belegt.
  /// Weniger geht nicht: Mit "−" kommt man nie darunter.
  int get _floor {
    if (shots.isEmpty) return minStrokes + penaltyStrokes;
    return _fromShots(shots);
  }

  /// Schläge aus der Karte: Kartenschläge + Strafen, auf dem Grün oder
  /// eingelocht + Putts.
  int _fromShots(List<Shot> list) {
    final done = list.isNotEmpty && (list.last.onGreen || holedOut);
    return list.length + penaltyStrokes + (done ? putts : 0);
  }

  /// Zusätzlich mit "+" eingetragene Schläge, wenn es Kartenschläge gibt
  /// (z. B. einen vergessenen Schlag). Bleibt erhalten, wenn danach weitere
  /// Kartenschläge oder Putts dazukommen.
  int get _extra => shots.isEmpty ? 0 : max(0, strokes - _fromShots(shots));

  HoleScore addStroke() => _copy(strokes: min(maxStrokes, strokes + 1));

  /// Weniger Schläge, aber nie weniger als belegt ([_floor]). Putts werden
  /// mitgekürzt, damit es nie mehr Putts als Schläge minus eins gibt (der
  /// erste Schlag ist nie ein Putt).
  HoleScore removeStroke() {
    // Ball auf dem Grün, nichts von Hand ergänzt: einen Putt weniger.
    final done = shots.isNotEmpty && (shots.last.onGreen || holedOut);
    if (done && _extra == 0 && putts > 0) {
      return _copy(strokes: strokes - 1, putts: putts - 1);
    }
    final newStrokes = max(_floor, strokes - 1);
    if (newStrokes == strokes) return this;
    return _copy(strokes: newStrokes, putts: min(putts, newStrokes - 1));
  }

  /// "Aufgehoben": Loch ohne fertiges Ergebnis. Im Total Par + 2 (oder die
  /// bisherigen Schläge, wenn es schon mehr waren).
  HoleScore pickUp() =>
      _copy(strokes: min(maxStrokes, max(strokes, par + 2)), pickedUp: true);

  /// Ball noch nicht auf dem Grün, aber das Loch ist fertig: [toGreen]
  /// Schläge bis aufs Grün und [newPutts] Putts nachtragen.
  HoleScore holeOut({required int toGreen, required int newPutts}) {
    final total = shots.length + penaltyStrokes + _extra + toGreen + newPutts;
    return _copy(
      strokes: total.clamp(minStrokes, maxStrokes),
      putts: newPutts,
      holedOut: true,
    );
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
    final newStrokes = shots.length + penaltyStrokes + _extra + newPutts;
    if (newPutts == putts || newStrokes > maxStrokes) return this;
    return _copy(strokes: newStrokes, putts: newPutts);
  }

  /// Läuft das Loch noch? Schläge erfasst, aber der Ball ist noch nicht
  /// auf dem Grün. Dann ist [strokes] ein Zwischenstand, kein Ergebnis.
  bool get inPlay =>
      shots.isNotEmpty && !shots.last.onGreen && !holedOut && !pickedUp;

  /// Wo der Ball gerade liegt: Ende des letzten Schlags. null = noch auf
  /// dem Abschlag.
  Shot? get lastShot => shots.isEmpty ? null : shots.last;

  /// Schlag erfassen (auch einen mit Strafe und Drop). Der Schlagzähler folgt automatisch,
  /// siehe [_withShots].
  HoleScore addShot(Shot shot) => _withShots([...shots, shot]);

  /// Letzten Schlag rückgängig machen. Bei einem Schlag mit Strafe
  /// verschwindet auch die Strafe dazu (die letzte dieser Art).
  HoleScore removeLastShot() {
    if (shots.isEmpty) return this;
    final rest = shots.sublist(0, shots.length - 1);
    final drop = shots.last.drop;
    final base = drop == null
        ? this
        : removePenalty(penalties.lastIndexOf(drop));
    return base._withShots(rest);
  }

  /// Setzt die Schläge passend zu [list]:
  /// - keine Schläge mehr: wieder der Wert von vor dem ersten Kartenschlag
  ///   ([manualStrokes]) plus Strafschläge,
  /// - Ball noch nicht auf dem Grün: Schläge plus Strafschläge,
  /// - Ball auf dem Grün: zusätzlich die Putts.
  /// Mit "+" zusätzlich eingetragene Schläge ([_extra]) bleiben dabei.
  ///
  /// Die Putts bleiben unterwegs unangetastet (Vorgabe 2), damit sie beim
  /// Erreichen des Grüns noch stimmen. Ein neuer Kartenschlag hebt
  /// "eingelocht" wieder auf.
  HoleScore _withShots(List<Shot> list) {
    if (list.isEmpty) {
      final manual = manualStrokes ?? par;
      return HoleScore(
        number: number,
        par: par,
        lengthMeters: lengthMeters,
        strokes: (manual + penaltyStrokes).clamp(minStrokes, maxStrokes),
        putts: putts,
        fairway: fairway,
        penalties: penalties,
      );
    }
    final onGreen = list.last.onGreen;
    final extra = _extra;
    final played = list.length + (onGreen ? putts : 0) + extra;
    final newStrokes = (played + penaltyStrokes).clamp(minStrokes, maxStrokes);
    return HoleScore(
      number: number,
      par: par,
      lengthMeters: lengthMeters,
      strokes: newStrokes,
      putts: onGreen ? min(putts, newStrokes - 1) : putts,
      fairway: fairway,
      penalties: penalties,
      shots: list,
      // Erster Kartenschlag: den Stand der Scorecard merken.
      manualStrokes: shots.isEmpty ? strokes - penaltyStrokes : manualStrokes,
    );
  }

  /// Fairway zurücksetzen (z. B. Abschlag ins Aus: nicht getroffen, Seite
  /// unbekannt). Zählt in der Statistik als verfehlt.
  HoleScore clearFairway() => HoleScore(
    number: number,
    par: par,
    lengthMeters: lengthMeters,
    strokes: strokes,
    putts: putts,
    penalties: penalties,
    shots: shots,
    holedOut: holedOut,
    manualStrokes: manualStrokes,
  );

  /// Kopie mit Änderungen. Jede Änderung hebt "aufgehoben" auf (man spielt
  /// das Loch ja offenbar weiter), ausser [pickedUp] wird mitgegeben.
  HoleScore _copy({
    int? strokes,
    int? putts,
    Fairway? fairway,
    List<PenaltyType>? penalties,
    bool pickedUp = false,
    bool? holedOut,
  }) {
    return HoleScore(
      number: number,
      par: par,
      lengthMeters: lengthMeters,
      strokes: strokes ?? this.strokes,
      putts: putts ?? this.putts,
      fairway: fairway ?? this.fairway,
      penalties: penalties ?? this.penalties,
      shots: shots,
      pickedUp: pickedUp,
      holedOut: holedOut ?? this.holedOut,
      manualStrokes: manualStrokes,
    );
  }
}
