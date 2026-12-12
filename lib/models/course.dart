import 'geo_point.dart';

/// Art eines Elements auf der Karte. Die Reihenfolge hier ist auch die
/// Zeichen-Reihenfolge: Weiter unten Liegendes wird später (also oben
/// drauf) gezeichnet, z. B. das Grün über dem Fairway.
enum FeatureKind {
  // Flächen
  woods, // Wald
  scrub, // Gebüsch
  wetland, // Feuchtgebiet, Schilf
  rough,
  drivingRange,
  fairway,
  tee,
  green,
  bunker,
  water, // Teich, See, Wasserhindernis
  building,
  // Linien
  outOfBounds, // Aus-Grenze
  stream, // Bach, Graben
  road,
  path, // Fussweg, Cart-Weg, Feldweg
  treeRow, // Baumreihe
  // Punkte
  tree, // Einzelbaum
  pin, // Fahnenposition auf dem Grün
}

/// Ein Element der Karte: eine Fläche, eine Linie oder ein Punkt.
class MapFeature {
  const MapFeature({required this.kind, required this.rings});

  final FeatureKind kind;

  /// Die Koordinaten. Fläche: ein oder mehrere Ringe (Aussenrand und
  /// "Löcher", z. B. eine Insel im Teich). Linie: meist ein Ring, der
  /// nicht geschlossen ist. Punkt: ein Ring mit einem Punkt.
  final List<List<GeoPoint>> rings;
}

/// Ein Loch, wie OSM es beschreibt: eine Linie vom Abschlag zum Grün.
class CourseHole {
  const CourseHole({
    required this.number,
    required this.line,
    this.par,
    this.handicap,
  });

  final int number;

  /// null = in OSM nicht eingetragen.
  final int? par;

  /// Schwierigkeit 1 (schwerstes) bis 18. null = unbekannt.
  final int? handicap;

  /// Spiellinie: erster Punkt Abschlag, letzter Punkt Grün.
  final List<GeoPoint> line;

  GeoPoint get tee => line.first;
  GeoPoint get green => line.last;

  /// Länge entlang der Spiellinie in Metern.
  int get lengthMeters => pathLength(line).round();
}

/// Ein Platz innerhalb einer Anlage, z. B. "18 Loch" und "9 Loch" beim
/// Golfpark Moossee. Die meisten Anlagen haben nur einen.
class CourseLayout {
  const CourseLayout({
    required this.name,
    required this.holes,
    required this.boundary,
  });

  final String name;

  /// Nach Nummer sortiert. Kann Lücken haben, wenn OSM Löcher fehlen.
  final List<CourseHole> holes;

  /// Umriss des Platzes.
  final List<GeoPoint> boundary;

  /// Wie viele Löcher der Platz haben sollte: 9 oder 18, abgeleitet von
  /// der höchsten Lochnummer.
  int get expectedHoles {
    final highest = holes.isEmpty ? 0 : holes.last.number;
    return highest <= 9 ? 9 : 18;
  }

  /// Lochnummern, die in OSM fehlen.
  List<int> get missingHoles {
    final known = {for (final h in holes) h.number};
    return [
      for (var n = 1; n <= expectedHoles; n++)
        if (!known.contains(n)) n,
    ];
  }
}

/// Alles, was wir aus OSM über eine Anlage wissen.
class CourseDetails {
  const CourseDetails({
    required this.name,
    required this.layouts,
    required this.features,
  });

  final String name;
  final List<CourseLayout> layouts;

  /// Alle Elemente für die Karte, in Zeichen-Reihenfolge sortiert.
  final List<MapFeature> features;
}
