import 'club.dart';
import 'round.dart';

/// Typische Distanz eines Schlägers.
class ClubDistance {
  const ClubDistance({
    required this.club,
    required this.meters,
    required this.shots,
  });

  /// Ab so vielen Schlägen gilt die Distanz als gemessen.
  static const minShots = 3;

  final Club club;

  /// Median der Schläge, falls gemessen, sonst [Club.defaultMeters].
  final int meters;

  /// Anzahl erfasster Schläge mit diesem Schläger.
  final int shots;

  bool get measured => shots >= minShots;
}

/// Distanzen aller Schläger aus [bag] (und aller anderen, mit denen
/// gespielt wurde), vom längsten zum kürzesten.
///
/// Median statt Durchschnitt: Ein getoppter Schlag (20 m) zieht den
/// Durchschnitt stark nach unten, den Median kaum.
List<ClubDistance> clubDistances(List<Round> rounds, List<Club> bag) {
  final byClub = <Club, List<int>>{};
  for (final round in rounds) {
    for (final hole in round.holes) {
      for (final shot in hole.shots) {
        final club = shot.club;
        // Schlag in die Strafe: Das Ziel ist die Drop-Stelle (oder, bei
        // "Alte Stelle", der Start), nicht wo der Ball hinflog.
        if (club == null || !club.exists || shot.isDrop) continue;
        (byClub[club] ??= []).add(shot.meters);
      }
    }
  }
  final clubs = {...bag, ...byClub.keys};
  return [
    for (final club in clubs)
      switch (byClub[club] ?? const <int>[]) {
        final m when m.length >= ClubDistance.minShots => ClubDistance(
          club: club,
          meters: _median(m),
          shots: m.length,
        ),
        final m => ClubDistance(
          club: club,
          meters: club.defaultMeters,
          shots: m.length,
        ),
      },
  ]..sort((a, b) => b.meters.compareTo(a.meters));
}

int _median(List<int> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : ((sorted[mid - 1] + sorted[mid]) / 2).round();
}

/// Schläger für [meters] aus dem Bag: der kürzeste, der noch so weit
/// kommt. Reicht keiner, der längste. Unter 20 m (Chip, Putt) kein
/// Vorschlag.
Club? suggestClub(int meters, List<ClubDistance> distances, List<Club> bag) {
  if (meters < 20) return null;
  final inBag = [
    for (final d in distances)
      if (bag.contains(d.club)) d,
  ];
  if (inBag.isEmpty) return null;
  final reaching = inBag.where((d) => d.meters >= meters);
  if (reaching.isEmpty) {
    return inBag.reduce((a, b) => a.meters >= b.meters ? a : b).club;
  }
  return reaching.reduce((a, b) => a.meters <= b.meters ? a : b).club;
}
