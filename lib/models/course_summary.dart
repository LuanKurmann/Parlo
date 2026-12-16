import 'geo_point.dart';

/// Ein Eintrag der Platzliste: nur das, was für Suche und Anzeige nötig
/// ist. Löcher und Formen kommen erst später aus OSM (Schritt 9a-3).
class CourseSummary {
  const CourseSummary({
    required this.name,
    required this.place,
    required this.latitude,
    required this.longitude,
    required this.osmIds,
  });

  /// Liest einen Eintrag aus assets/courses_ch.json.
  ///
  /// `factory` ist ein Konstruktor, der selbst entscheidet, was er
  /// zurückgibt, hier: Werte aus einer JSON-Map herausholen.
  factory CourseSummary.fromJson(Map<String, dynamic> json) => CourseSummary(
    name: json['name'] as String,
    place: json['place'] as String,
    latitude: (json['lat'] as num).toDouble(),
    longitude: (json['lon'] as num).toDouble(),
    osmIds: (json['osm'] as List).cast<String>(),
  );

  final String name;

  /// Ortschaft, z. B. "Münchenbuchsee".
  final String place;

  /// Mittelpunkt des Platzes in Grad (WGS84, wie GPS).
  final double latitude;
  final double longitude;

  GeoPoint get location => GeoPoint(latitude, longitude);

  /// OSM-Flächen des Platzes, z. B. ["way/164019638"]. Mehrere, wenn eine
  /// Anlage aus mehreren Plätzen besteht (18 Loch + Kurzplatz).
  final List<String> osmIds;

  /// Passt der Platz zum Suchbegriff? Gesucht wird in Name und Ort,
  /// ohne Gross-/Kleinschreibung und ohne Umlaute/Akzente:
  /// "zurich" und "zuerich" finden "Zürich", "neuchatel" findet "Neuchâtel".
  bool matches(String query) {
    final words = normalizeForSearch(query)
        .split(' ')
        .where((w) => w.isNotEmpty);
    final text = normalizeForSearch('$name $place');
    final folded = _foldUmlautSpelling(text);
    // Jedes eingegebene Wort muss vorkommen, die Reihenfolge ist egal.
    // Zweiter Versuch mit "ue" → "u" usw. auf beiden Seiten. Nur als
    // Zusatz: Immer gefaltet würde "enkirch" "Neuenkirch" nicht finden.
    return words.every(
      (w) => text.contains(w) || folded.contains(_foldUmlautSpelling(w)),
    );
  }
}

const _accents = {
  'ä': 'a', 'ö': 'o', 'ü': 'u', 'à': 'a', 'â': 'a', 'á': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i', 'ï': 'i', 'í': 'i',
  'ô': 'o', 'ó': 'o', 'ù': 'u', 'û': 'u', 'ú': 'u', 'ç': 'c', 'ß': 'ss',
};

/// Kleinbuchstaben ohne Akzente, damit die Suche tolerant ist.
String normalizeForSearch(String text) =>
    text.toLowerCase().split('').map((c) => _accents[c] ?? c).join();

/// "ae"/"oe"/"ue" (Ersatz für ä, ö, ü) wie die Umlaute behandeln.
String _foldUmlautSpelling(String text) =>
    text.replaceAll('ae', 'a').replaceAll('oe', 'o').replaceAll('ue', 'u');

/// Plätze nach Entfernung zu [from] sortiert, nächster zuerst.
List<CourseSummary> sortByDistance(
  List<CourseSummary> courses,
  GeoPoint from,
) => [...courses]
  ..sort(
    (a, b) =>
        a.location.distanceTo(from).compareTo(b.location.distanceTo(from)),
  );

/// Sucht in [courses]. Leerer Suchbegriff: alle Plätze.
List<CourseSummary> searchCourses(List<CourseSummary> courses, String query) =>
    query.trim().isEmpty
    ? courses
    : courses.where((c) => c.matches(query)).toList();
