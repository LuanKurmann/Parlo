import 'geo_point.dart';

/// Schläger im Standard-Bag. Gespeichert wird der Name (z. B. "iron7"),
/// deshalb dürfen die Namen nicht umbenannt werden.
enum Club {
  driver('Driver', 'Dr'),
  wood3('Holz 3', 'H3'),
  hybrid('Hybrid', 'Hy'),
  iron4('Eisen 4', 'E4'),
  iron5('Eisen 5', 'E5'),
  iron6('Eisen 6', 'E6'),
  iron7('Eisen 7', 'E7'),
  iron8('Eisen 8', 'E8'),
  iron9('Eisen 9', 'E9'),
  pitchingWedge('Pitching Wedge', 'PW'),
  gapWedge('Gap Wedge', 'GW'),
  sandWedge('Sand Wedge', 'SW'),
  lobWedge('Lob Wedge', 'LW');

  const Club(this.label, this.short);

  final String label;

  /// Kurzform für enge Stellen (Chips, Verlauf).
  final String short;
}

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
