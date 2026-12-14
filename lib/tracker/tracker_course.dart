import 'dart:convert';
import 'dart:math';

import '../models/club_distances.dart';
import '../models/course.dart';
import '../models/course_summary.dart';
import '../models/geo_point.dart';
import '../models/green.dart';

/// Woher der Tracker-Bildschirm Plätze bekommt (von der AppShell).
class TrackerCourseSource {
  const TrackerCourseSource({
    required this.courses,
    required this.load,
    this.clubs = const [],
  });

  /// Schläger aus dem Bag mit ihren Distanzen (für die Auswahl nach einem
  /// Schlag auf dem Tracker), vom längsten zum kürzesten.
  final List<ClubDistance> clubs;

  /// Alle bekannten Plätze (Katalog).
  final List<CourseSummary> courses;

  /// Details eines Platzes (gespeichert, mitgeliefert oder aus OSM).
  final Future<CourseDetails> Function(CourseSummary course) load;
}

/// Höchstens so viele Punkte pro Grün-Umriss (der Tracker nimmt bis 32).
const trackerOutlinePoints = 24;

/// Ein Platz als kompaktes Paket für den Tracker (Format siehe
/// hardware/tracker/main/course.h). Pro Loch nur, was die Anzeige
/// braucht: Par, Abschlag, Grün-Mitte und ein vereinfachter Umriss für
/// vorne/hinten. Statt Hunderten KB OSM-Daten wenige KB.
///
/// [id] bestimmt den Dateinamen auf dem Tracker: Derselbe Platz nochmals
/// geschickt ersetzt den alten.
String trackerCourseJson({
  required String id,
  required CourseDetails course,
  required CourseLayout layout,
  List<ClubDistance> clubs = const [],
}) {
  final greens = greensFor(course, layout);
  return jsonEncode({
    'v': 1,
    'id': id,
    'name': asciiForTracker(course.name),
    'layout': asciiForTracker(layout.name),
    // Bag: [Schlüssel, Name, typische Meter]. Höchstens 16 (der Tracker
    // nimmt nicht mehr), im Bag sind ohnehin höchstens 14.
    if (clubs.isNotEmpty)
      'c': [
        for (final c in clubs.take(16))
          [c.club.key, asciiForTracker(c.club.label), c.meters],
      ],
    'holes': [
      for (final hole in layout.holes)
        {
          'n': hole.number,
          if (hole.par != null) 'p': hole.par,
          if (hole.hasLine) 't': _point(hole.tee),
          if (greens[hole.number] case final green?) ...{
            'g': _point(green.center),
            if (green.outline.isNotEmpty)
              'o': [
                for (final p in simplifyOutline(
                  green.outline,
                  trackerOutlinePoints,
                ))
                  _point(p),
              ],
          },
        },
    ],
  });
}

/// 6 Nachkommastellen: etwa 10 cm, genauer als jedes GPS.
List<double> _point(GeoPoint p) => [
  double.parse(p.lat.toStringAsFixed(6)),
  double.parse(p.lon.toStringAsFixed(6)),
];

/// Nimmt aus [outline] höchstens [maxPoints] gleichmässig verteilte
/// Punkte. Für vorne/hinten reicht das: Der Fehler ist höchstens der
/// halbe Abstand zweier übrig gebliebener Punkte (bei Grüns ein paar Meter
/// Umfang geteilt durch 24, also unter einem Meter).
List<GeoPoint> simplifyOutline(List<GeoPoint> outline, int maxPoints) {
  // Ein geschlossener Ring endet mit dem Startpunkt: den doppelten weglassen
  final ring = outline.length > 1 && outline.first == outline.last
      ? outline.sublist(0, outline.length - 1)
      : outline;
  if (ring.length <= maxPoints) return ring;
  return [
    for (var i = 0; i < maxPoints; i++)
      ring[min(ring.length - 1, (i * ring.length / maxPoints).floor())],
  ];
}

/// Die Schrift auf dem Tracker kennt nur ASCII: Umlaute ausschreiben,
/// Akzente weglassen, alles andere durch "?" ersetzen.
String asciiForTracker(String text) {
  const replacements = {
    'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'Ä': 'Ae', 'Ö': 'Oe', 'Ü': 'Ue', //
    'ß': 'ss', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'à': 'a', 'â': 'a',
    'á': 'a', 'î': 'i', 'ï': 'i', 'í': 'i', 'ô': 'o', 'ó': 'o', 'ò': 'o',
    'û': 'u', 'ù': 'u', 'ú': 'u', 'ç': 'c', 'ñ': 'n', 'É': 'E', 'È': 'E',
    'À': 'A', 'Ç': 'C', '’': "'", '–': '-', '—': '-',
  };
  final out = StringBuffer();
  for (final char in text.characters) {
    final code = char.codeUnitAt(0);
    if (char.length == 1 && code >= 0x20 && code < 0x7f) {
      out.write(char);
    } else {
      out.write(replacements[char] ?? '?');
    }
  }
  return out.toString();
}

extension on String {
  /// Einzelne Zeichen (Dart-Strings sind UTF-16; Umlaute sind ein Zeichen).
  Iterable<String> get characters => runes.map(String.fromCharCode);
}
