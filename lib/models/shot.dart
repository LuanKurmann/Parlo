import 'club.dart';
import 'geo_point.dart';
import 'penalty.dart';

// Wer shot.dart importiert, bekommt Club gleich mit.
export 'club.dart';

/// Ein Schlag: von wo nach wo der Ball flog, optional mit Schläger.
class Shot {
  const Shot({
    required this.from,
    required this.to,
    this.club,
    this.onGreen = false,
    this.drop,
    this.back = false,
  });

  final GeoPoint from;

  /// Wo der Ball danach liegt.
  final GeoPoint to;
  final Club? club;

  /// Liegt der Ball nach diesem Schlag auf dem Grün? Wird beim Erfassen
  /// bestimmt (Umriss aus OSM) und gespeichert, damit "Rückgängig" nicht
  /// nochmals rechnen muss.
  final bool onGreen;

  /// Kein Schlag, sondern ein Drop nach einer Strafe dieser Art: Der Ball
  /// wird von [from] nach [to] versetzt. Zählt nicht als Schlag (die
  /// Strafe steht in `HoleScore.penalties`).
  final PenaltyType? drop;

  /// Drop an der alten Stelle, von wo der letzte Schlag gespielt wurde
  /// ("Schlag und Distanz", z. B. nach Aus).
  final bool back;

  bool get isDrop => drop != null;

  int get meters => from.distanceTo(to).round();
}
