import 'round.dart';

/// Kennzahlen über alle beendeten Runden.
///
/// Reine Rechnung ohne Flutter: Bekommt eine Liste von Runden und rechnet
/// Durchschnitte aus. Werte sind `null`, wenn es nichts zu rechnen gibt
/// (z. B. noch keine Runde, oder nur Par-3-Löcher ohne Fairway).
class RoundStats {
  RoundStats._({
    required this.fairwayPercent,
    required this.puttsPerHole,
    required this.penaltiesPerRound,
    required this.trend,
  });

  /// [rounds] in beliebiger Reihenfolge; der Verlauf wird nach Datum sortiert.
  factory RoundStats.from(List<Round> rounds, {int trendLength = 10}) {
    final holes = [for (final round in rounds) ...round.scoredHoles];
    final fairwayHoles = holes.where((h) => h.fairwayRecorded).length;
    final fairwaysHit = rounds.fold(0, (sum, r) => sum + r.fairwaysHit);
    final putts = rounds.fold(0, (sum, r) => sum + r.totalPutts);
    final penalties = rounds.fold(0, (sum, r) => sum + r.penaltyStrokes);

    // Kopie sortieren (älteste zuerst), die übergebene Liste bleibt unverändert.
    final byDate = [...rounds]..sort((a, b) => a.date.compareTo(b.date));
    final start = byDate.length > trendLength ? byDate.length - trendLength : 0;

    return RoundStats._(
      fairwayPercent: fairwayHoles == 0
          ? null
          : (fairwaysHit * 100 / fairwayHoles).round(),
      puttsPerHole: holes.isEmpty ? null : putts / holes.length,
      penaltiesPerRound: rounds.isEmpty ? null : penalties / rounds.length,
      trend: byDate.sublist(start),
    );
  }

  /// Anteil getroffener Fairways in Prozent (nur Par 4 und 5).
  final int? fairwayPercent;

  /// Durchschnittliche Putts pro Loch.
  final double? puttsPerHole;

  /// Durchschnittliche Strafschläge pro Runde.
  final double? penaltiesPerRound;

  /// Die letzten Runden für den Ergebnis-Verlauf, älteste zuerst.
  final List<Round> trend;
}
