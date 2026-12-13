import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
    this.requestTimeout = const Duration(seconds: 100),
    Future<void> Function(Duration)? wait,
  }) : _client = client ?? http.Client(),
       _wait = wait ?? Future<void>.delayed;

  /// Der Reihe nach gefragt:
  /// - overpass.osm.ch: Server des Vereins Swiss OpenStreetMap (SOSM),
  ///   nur Schweizer Daten, schnell.
  /// - Private.coffee: erlaubt kommerzielle Nutzung ausdrücklich, als
  ///   Ersatz, wenn der erste ausfällt.
  /// overpass-api.de (FOSSGIS) bittet kommerzielle Apps, es nicht zu nutzen.
  static const defaultServers = [
    'https://overpass.osm.ch/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  /// Die Betreiber verlangen einen User-Agent, der die App erkennbar macht.
  static const userAgent =
      'Parlo/1.0 (Golf-App; +https://github.com/LuanKurmann/Parlo)';

  final http.Client _client;
  final List<String> servers;
  final int attempts;
  final Duration firstDelay;

  /// So lange warten wir auf eine Antwort. Etwas länger als das Limit in
  /// der Abfrage (`[timeout:90]`), damit der Server zuerst aufgibt.
  final Duration requestTimeout;

  /// Austauschbar, damit Tests nicht wirklich warten müssen.
  final Future<void> Function(Duration) _wait;

  /// Meldung, wenn kein Server erreichbar war (kein Internet, Flugmodus,
  /// WLAN mit Anmeldeseite).
  static const offlineMessage =
      'Keine Verbindung zum Internet. Prüf deine Verbindung und versuch es '
      'nochmals.';

  /// Meldung, wenn Server erreichbar waren, aber keine Daten lieferten.
  static const serverMessage =
      'Die OpenStreetMap-Server antworten gerade nicht. Versuch es in ein '
      'paar Minuten nochmals.';

  /// Führt [query] aus und gibt die JSON-Antwort zurück.
  ///
  /// Ist in einer ganzen Runde kein einziger Server erreichbar, gibt es
  /// gleich die Meldung "Keine Verbindung": Ohne Internet hilft Warten
  /// nicht, und man soll nicht eine Viertelminute auf die Ladeanzeige
  /// starren.
  Future<Map<String, dynamic>> query(String query) async {
    var delay = firstDelay;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      var reachedAny = false;
      for (final server in servers) {
        final result = await _tryServer(server, query);
        if (result.json case final json?) return json;
        reachedAny |= result.reached;
      }
      if (!reachedAny) throw const OverpassException(offlineMessage);
      if (attempt < attempts) {
        await _wait(delay);
        delay *= 2;
      }
    }
    throw const OverpassException(serverMessage);
  }

  /// Ein Versuch bei einem Server. [json] null = hat nicht geklappt;
  /// [reached] = der Server hat überhaupt geantwortet.
  Future<({Map<String, dynamic>? json, bool reached})> _tryServer(
    String server,
    String query,
  ) async {
    const failed = (json: null, reached: true);
    const unreachable = (json: null, reached: false);
    try {
      final response = await _client
          .post(
            Uri.parse(server),
            headers: const {'User-Agent': userAgent},
            // Als Formular senden: data=<Abfrage>
            body: {'data': query},
          )
          .timeout(requestTimeout);
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (response.statusCode != 200 || !body.trimLeft().startsWith('{')) {
        return failed;
      }
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic> || json['elements'] is! List) {
        return failed;
      }
      // Eine Zeitüberschreitung auf dem Server steht als "remark" im JSON.
      final remark = json['remark'];
      if (remark is String && remark.contains('error')) return failed;
      return (json: json, reached: true);
    } on TimeoutException {
      return failed; // erreicht, aber zu langsam
    } on http.ClientException {
      return unreachable; // z. B. kein Internet
    } on IOException {
      return unreachable; // z. B. Zertifikat falsch (WLAN mit Anmeldeseite)
    } on FormatException {
      return failed; // kaputtes JSON
    }
  }

  void close() => _client.close();
}

/// Abfrage für alle Details einer Anlage: die Umrisse der Plätze, alles
/// innerhalb (Löcher, Grüns, Bunker, Wege, Gebäude, Bäume …) und Natur
/// knapp ausserhalb (Wald, Bäche, Gebäude am Rand).
///
/// [osmIds] wie "way/164019638" oder "relation/11544398".
///
/// [serverSeconds]: so lange darf der Server rechnen. Die App bleibt beim
/// Standard; das Werkzeug für die mitgelieferten Daten darf länger.
String courseDetailsQuery(List<String> osmIds, {int serverSeconds = 90}) {
  final ids = osmIds.map((id) {
    final [type, number] = id.split('/');
    return '$type($number);';
  }).join();
  return '''
[out:json][timeout:$serverSeconds];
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
