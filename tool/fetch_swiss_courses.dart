// Erzeugt assets/courses_ch.json: alle Golfplätze der Schweiz aus
// OpenStreetMap (Name, Position, Ort, Lochzahl).
//
// Ausführen (nur nötig, wenn die Liste aktualisiert werden soll):
//   dart run tool/fetch_swiss_courses.dart
//
// Läuft nicht in der App, sondern einmal auf dem Mac. Daten: © OpenStreetMap-
// Mitwirkende, Lizenz ODbL.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const _servers = [
  'https://overpass-api.de/api/interpreter',
  'https://overpass.private.coffee/api/interpreter',
];

// Alle Flächen leisure=golf_course in der Schweiz (ISO-Code CH).
// `out center tags`: pro Platz nur Mittelpunkt und Tags, keine Formen.
const _query = '''
[out:json][timeout:90];
area["ISO3166-1"="CH"][admin_level=2]->.ch;
(
  way["leisure"="golf_course"](area.ch);
  relation["leisure"="golf_course"](area.ch);
);
out center tags;
''';

// Alle Ortschaften der Schweiz, um Plätzen ohne Adresse einen Ort zu geben.
const _placesQuery = r'''
[out:json][timeout:90];
area["ISO3166-1"="CH"][admin_level=2]->.ch;
node["place"~"^(city|town|village)$"](area.ch);
out body;
''';

/// Namen, die in OSM als Golfplatz eingetragen sind, aber keiner sind.
final _notGolf = RegExp(
  r'footgolf|minigolf|swingolf|^driving range$',
  caseSensitive: false,
);

Future<void> main() async {
  final courses = await _elements(_query);
  final places = (await _elements(_placesQuery))
      .where((p) => p['tags']?['name'] != null)
      .toList();

  // Gleichnamige Flächen (z. B. 18-Loch- und Kurzplatz) zu einem Eintrag
  // zusammenfassen. Die Detail-Seite trennt sie später wieder.
  final byName = <String, List<Map<String, dynamic>>>{};
  for (final e in courses) {
    final name = e['tags']?['name'] as String?;
    if (name == null || e['center'] == null) continue; // nicht suchbar
    if (_notGolf.hasMatch(name)) continue;
    byName.putIfAbsent(name, () => []).add(e);
  }

  final out = <Map<String, Object?>>[];
  for (final MapEntry(key: name, value: parts) in byName.entries) {
    double avg(String k) =>
        parts
            .map((p) => (p['center'][k] as num).toDouble())
            .reduce((a, b) => a + b) /
        parts.length;
    final lat = avg('lat'), lon = avg('lon');
    final tags = parts.map((p) => (p['tags'] as Map).cast<String, String>());
    final place =
        tags
            .map((t) => t['addr:city'] ?? t['addr:place'])
            .nonNulls
            .firstOrNull ??
        _nearest(places, lat, lon);
    out.add({
      'name': name,
      'place': place,
      // 5 Nachkommastellen = etwa 1 m genau, reicht für Suche und Distanz.
      'lat': double.parse(lat.toStringAsFixed(5)),
      'lon': double.parse(lon.toStringAsFixed(5)),
      'osm': [for (final p in parts) '${p['type']}/${p['id']}'],
    });
  }
  out.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  final file = {
    'source': '© OpenStreetMap-Mitwirkende, ODbL',
    'generated': DateTime.now().toUtc().toIso8601String().substring(0, 10),
    'courses': out,
  };
  const encoder = JsonEncoder.withIndent(' ');
  await File('assets/courses_ch.json')
      .writeAsString('${encoder.convert(file)}\n');
  stdout.writeln('${out.length} Plätze gespeichert.');
}

/// Name der nächstgelegenen Ortschaft. Für kurze Strecken reicht es,
/// die Längengrade mit cos(Breite) zu stauchen (Erde als flache Ebene).
String? _nearest(List<Map<String, dynamic>> places, double lat, double lon) {
  final k = cos(lat * pi / 180);
  String? best;
  var bestD = double.infinity;
  for (final p in places) {
    final dy = (p['lat'] as num) - lat;
    final dx = ((p['lon'] as num) - lon) * k;
    final d = dx * dx + dy * dy;
    if (d < bestD) {
      bestD = d;
      best = p['tags']['name'] as String;
    }
  }
  return best;
}

Future<List<Map<String, dynamic>>> _elements(String query) async {
  final json = await _fetch(query);
  return (json['elements'] as List).cast<Map<String, dynamic>>();
}

/// Fragt die Server der Reihe nach, mit Pause dazwischen.
Future<Map<String, dynamic>> _fetch(String query) async {
  final client = HttpClient()..userAgent = 'parlo-course-list/1.0';
  try {
    for (var attempt = 0; attempt < 3; attempt++) {
      for (final server in _servers) {
        try {
          final request = await client.postUrl(Uri.parse(server));
          request.headers.contentType = ContentType(
            'application',
            'x-www-form-urlencoded',
          );
          request.write('data=${Uri.encodeQueryComponent(query)}');
          final response = await request.close();
          final body = await response.transform(utf8.decoder).join();
          // Überlastete Server antworten manchmal mit 200, aber mit einer
          // Fehlermeldung statt JSON. Deshalb auch den Inhalt prüfen.
          if (response.statusCode == 200 && body.trimLeft().startsWith('{')) {
            return jsonDecode(body) as Map<String, dynamic>;
          }
          stderr.writeln('$server: HTTP ${response.statusCode}');
        } on IOException catch (e) {
          stderr.writeln('$server: $e');
        }
      }
      await Future<void>.delayed(Duration(seconds: 15 * (attempt + 1)));
    }
    throw StateError('Kein Server hat geantwortet.');
  } finally {
    client.close();
  }
}
