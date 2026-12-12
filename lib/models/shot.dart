import 'club.dart';
import 'geo_point.dart';

// Wer shot.dart importiert, bekommt Club gleich mit.
export 'club.dart';

/// Ein Schlag: von wo nach wo der Ball flog, optional mit Schläger.
class Shot {
  const Shot({
    required this.from,
    required this.to,
    this.club,
    this.onGreen = false,
  });

  final GeoPoint from;

  /// Wo der Ball danach liegt.
  final GeoPoint to;
  final Club? club;

  /// Liegt der Ball nach diesem Schlag auf dem Grün? Wird beim Erfassen
  /// bestimmt (Umriss aus OSM) und gespeichert, damit "Rückgängig" nicht
  /// nochmals rechnen muss.
  final bool onGreen;

  int get meters => from.distanceTo(to).round();
}
