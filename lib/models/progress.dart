import 'dart:math' as math;

import 'hole_score.dart';
import 'round.dart';

/// XP, Level und Abzeichen, berechnet aus den beendeten Runden.
///
/// Nichts davon wird gespeichert: Alles lässt sich jederzeit aus den
/// Runden neu ausrechnen. So können XP und Runden nie auseinanderlaufen,
/// und eine Regeländerung gilt automatisch auch für alte Runden.
class Progress {
  Progress._(this.xp, this.badges);

  factory Progress.from(List<Round> rounds) {
    final xp = rounds.fold(0, (sum, r) => sum + xpForRound(r));
    return Progress._(xp, _badges(rounds));
  }

  static const xpPerLevel = 200;

  /// XP für ein Loch: +10 fürs Spielen, +10 bei Par,
  /// +25 bei Birdie oder besser. Aufgehoben: nichts.
  static int xpForHole(HoleScore hole) => hole.pickedUp
      ? 0
      : 10 + (hole.toPar < 0 ? 25 : (hole.toPar == 0 ? 10 : 0));

  static int xpForRound(Round round) =>
      round.holes.fold(0, (sum, h) => sum + xpForHole(h));

  final int xp;
  final List<Achievement> badges;

  /// Level 1 bei 0–199 XP, Level 2 ab 200 XP, ...
  /// `~/` ist die ganzzahlige Division: 340 ~/ 200 = 1.
  int get level => xp ~/ xpPerLevel + 1;

  /// XP innerhalb des aktuellen Levels (0–199).
  int get xpInLevel => xp % xpPerLevel;

  int get xpToNextLevel => xpPerLevel - xpInLevel;

  int get earnedBadges => badges.where((b) => b.earned).length;
}

/// Ein Abzeichen mit Fortschritt, z. B. "10 Runden: 3 von 10".
///
/// Nicht "Badge" genannt: Flutter hat schon ein Widget `Badge`,
/// die Namen würden sonst kollidieren.
class Achievement {
  const Achievement({
    required this.glyph,
    required this.name,
    required this.description,
    required this.current,
    required this.goal,
    required this.progressText,
  });

  /// Kurzes Zeichen auf dem Abzeichen, z. B. "3×".
  final String glyph;
  final String name;
  final String description;
  final int current;
  final int goal;
  final String progressText;

  bool get earned => current >= goal;

  /// Fortschritt von 0.0 bis 1.0, für den Balken.
  double get fraction => math.min(1, current / goal);
}

List<Achievement> _badges(List<Round> rounds) {
  final holes = [for (final r in rounds) ...r.scoredHoles];
  final anyBirdie = holes.any((h) => h.toPar < 0);
  final streak = rounds.fold(0, (best, r) => math.max(best, _parStreak(r)));

  final full = rounds.where((r) => r.holes.length == 18);
  final best18 = full.isEmpty
      ? null
      : full.map((r) => r.totalStrokes).reduce(math.min);

  // Nur Runden mit gewerteten Löchern: Sonst gäbe es 0 / 0 = NaN.
  final puttRounds = rounds.where((r) => r.scoredHoles.isNotEmpty);
  final bestPutts = puttRounds.isEmpty
      ? null
      : puttRounds
            .map((r) => r.totalPutts / r.scoredHoles.length)
            .reduce((a, b) => math.min(a, b));

  return [
    Achievement(
      glyph: '1',
      name: 'Erste Runde',
      description: 'Schliesse deine erste Runde ab.',
      current: math.min(rounds.length, 1),
      goal: 1,
      progressText: rounds.isEmpty ? 'Noch keine Runde' : 'Geschafft',
    ),
    Achievement(
      glyph: '−1',
      name: 'Erster Birdie',
      description: 'Spiele ein Loch einen Schlag unter Par.',
      current: anyBirdie ? 1 : 0,
      goal: 1,
      progressText: anyBirdie ? 'Geschafft' : 'Noch kein Birdie',
    ),
    Achievement(
      glyph: '3×',
      name: 'Par-Serie',
      description: 'Spiele drei Löcher in Folge Par oder besser.',
      current: math.min(streak, 3),
      goal: 3,
      progressText: streak >= 3 ? 'Geschafft' : 'Längste Serie: $streak von 3',
    ),
    Achievement(
      glyph: '99',
      name: 'Unter 100',
      description: 'Beende eine 18-Loch-Runde mit weniger als 100 Schlägen.',
      current: best18 != null && best18 < 100 ? 1 : 0,
      goal: 1,
      progressText: best18 == null
          ? 'Noch keine 18-Loch-Runde'
          : 'Bestes Ergebnis: $best18',
    ),
    Achievement(
      glyph: '10',
      name: '10 Runden',
      description: 'Erfasse zehn Runden.',
      current: math.min(rounds.length, 10),
      goal: 10,
      progressText: '${math.min(rounds.length, 10)} von 10 Runden',
    ),
    Achievement(
      glyph: 'P',
      name: 'Putt-Meister',
      description: 'Beende eine Runde mit höchstens 1.6 Putts pro Loch.',
      // Kleine Toleranz, weil Kommazahlen im Computer ungenau sind.
      current: bestPutts != null && bestPutts <= 1.6 + 1e-9 ? 1 : 0,
      goal: 1,
      progressText: bestPutts == null
          ? 'Noch keine Runde'
          : 'Bester Wert: ${bestPutts.toStringAsFixed(1)} Putts pro Loch',
    ),
  ];
}

/// Längste Folge von Löchern mit Par oder besser in einer Runde.
int _parStreak(Round round) {
  var best = 0;
  var current = 0;
  for (final hole in round.holes) {
    current = !hole.pickedUp && hole.toPar <= 0 ? current + 1 : 0;
    best = math.max(best, current);
  }
  return best;
}

/// Was eine eben beendete Runde gebracht hat: XP, neue Abzeichen, Level-Up.
///
/// Rechnet den Fortschritt zweimal: ohne und mit der neuen Runde.
/// Der Unterschied ist die Belohnung.
class RoundReward {
  RoundReward._(this.xp, this.before, this.after);

  /// [earlier]: alle Runden, die vorher schon beendet waren.
  factory RoundReward.of(Round round, {required List<Round> earlier}) =>
      RoundReward._(
        Progress.xpForRound(round),
        Progress.from(earlier),
        Progress.from([round, ...earlier]),
      );

  final int xp;
  final Progress before;
  final Progress after;

  bool get levelUp => after.level > before.level;

  /// Abzeichen, die vorher gesperrt waren und jetzt verdient sind.
  /// Die Liste der Abzeichen hat immer dieselbe Reihenfolge, deshalb
  /// lässt sich Position i vorher und nachher vergleichen.
  List<Achievement> get newBadges => [
    for (var i = 0; i < after.badges.length; i++)
      if (after.badges[i].earned && !before.badges[i].earned) after.badges[i],
  ];
}
