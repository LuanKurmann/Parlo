import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Fehler beim Laden aus OpenStreetMap, mit einer Meldung für die App.
class OverpassException implements Exception {
  const OverpassException(this.message);

  final String message;

  @override
  String toString() => 'OverpassException: $message';
}

/// Schickt Abfragen an die Overpass API von OpenStreetMap.
///
/// Die öffentlichen Server sind oft überlastet. Deshalb:
/// - mehrere Server der Reihe nach probieren,
/// - bei Misserfolg warten und es nochmals versuchen, jedes Mal länger
///   ("exponential backoff", so wie es die Betreiber verlangen),
/// - den Inhalt prüfen: Überlastete Server antworten manchmal mit
///   "200 OK", aber mit einer Fehlerseite statt JSON.
class OverpassClient {
  OverpassClient({
    http.Client? client,
    this.servers = defaultServers,
    this.attempts = 3,
    this.firstDelay = const Duration(seconds: 5),
    Future<void> Function(Duration)? wait,
  }) : _client = client ?? http.Client(),
       _wait = wait ?? Future<void>.delayed;

  /// Nur Server, deren Betreiber kommerzielle Apps erlauben. overpass-api.de
  /// (FOSSGIS) bittet kommerzielle Nutzer, einen anderen Server zu nehmen;
  /// Private.coffee erlaubt es ausdrücklich.
  static const defaultServers = [
    'https://overpass.private.coffee/api/interpreter',
  ];

  /// Die Betreiber verlangen einen User-Agent, der die App erkennbar macht.
  static const userAgent =
      'Parlo/1.0 (Golf-App; +https://github.com/LuanKurmann/Parlo)';

  final http.Client _client;
  final List<String> servers;
  final int attempts;
  final Duration firstDelay;

  /// Austauschbar, damit Tests nicht wirklich warten müssen.
  final Future<void> Function(Duration) _wait;

  /// Führt [query] aus und gibt die JSON-Antwort zurück.
  Future<Map<String, dynamic>> query(String query) async {
    var delay = firstDelay;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      for (final server in servers) {
        final json = await _tryServer(server, query);
        if (json != null) return json;
      }
      if (attempt < attempts) {
        await _wait(delay);
        delay *= 2;
      }
    }
    throw const OverpassException(
      'Die Kartendaten konnten nicht geladen werden. Die OpenStreetMap-Server '
      'sind gerade ausgelastet. Versuch es in ein paar Minuten nochmals.',
    );
  }

  /// Ein Versuch bei einem Server. null = hat nicht geklappt.
  Future<Map<String, dynamic>?> _tryServer(String server, String query) async {
    try {
      final response = await _client
          .post(
            Uri.parse(server),
            headers: const {'User-Agent': userAgent},
            // Als Formular senden: data=<Abfrage>
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 100));
      final body = utf8.decode(response.bodyBytes);
      if (response.statusCode != 200 || !body.trimLeft().startsWith('{')) {
        return null;
      }
      final json = jsonDecode(body) as Map<String, dynamic>;
      // Eine Zeitüberschreitung auf dem Server steht als "remark" im JSON.
      final remark = json['remark'] as String?;
      if (remark != null && remark.contains('error')) return null;
      return json;
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null; // z. B. kein Internet
    } on FormatException {
      return null; // kaputtes JSON
    }
  }

  void close() => _client.close();
}

/// Abfrage für alle Details einer Anlage: die Umrisse der Plätze, alles
/// innerhalb (Löcher, Grüns, Bunker, Wege, Gebäude, Bäume …) und Natur
/// knapp ausserhalb (Wald, Bäche, Gebäude am Rand).
///
/// [osmIds] wie "way/164019638" oder "relation/11544398".
String courseDetailsQuery(List<String> osmIds) {
  final ids = osmIds.map((id) {
    final [type, number] = id.split('/');
    return '$type($number);';
  }).join();
  return '''
[out:json][timeout:90];
($ids)->.c;
.c out geom;
.c map_to_area->.a;
(
  nwr(area.a)["golf"];
  nwr(area.a)["natural"];
  nwr(area.a)["waterway"];
  nwr(area.a)["landuse"];
  nwr(area.a)["building"];
  nwr(area.a)["highway"];
  nwr(around.c:120)["natural"];
  nwr(around.c:120)["waterway"];
  nwr(around.c:120)["building"];
  nwr(around.c:120)["landuse"~"^(forest|reservoir|basin)\$"];
);
out geom;
''';
}
