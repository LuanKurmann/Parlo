import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parlo/data/osm/overpass_client.dart';

void main() {
  const ok = '{"elements": [{"type": "node", "id": 1}]}';

  /// Client mit vorgegebenen Antworten der Reihe nach. Merkt sich, welche
  /// Server gefragt und wie lange gewartet wurde.
  ({OverpassClient client, List<String> asked, List<Duration> waited}) setup(
    List<http.Response> responses,
  ) {
    final asked = <String>[];
    final waited = <Duration>[];
    var i = 0;
    final mock = MockClient((request) async {
      asked.add(request.url.host);
      return responses[i++];
    });
    final client = OverpassClient(
      client: mock,
      servers: const ['https://a.test/api', 'https://b.test/api'],
      wait: (d) async => waited.add(d),
    );
    return (client: client, asked: asked, waited: waited);
  }

  test('erste Antwort klappt', () async {
    final s = setup([http.Response(ok, 200)]);
    final json = await s.client.query('q');
    expect(json['elements'], hasLength(1));
    expect(s.asked, ['a.test']);
  });

  test('überlasteter Server: weiter zum nächsten', () async {
    final s = setup([
      http.Response('# 502 Gateway Timeout', 502),
      http.Response(ok, 200),
    ]);
    await s.client.query('q');
    expect(s.asked, ['a.test', 'b.test']);
    expect(s.waited, isEmpty);
  });

  test('200, aber Fehlerseite statt JSON, zählt als Fehler', () async {
    final s = setup([
      http.Response('<?xml version="1.0"?><html>busy</html>', 200),
      http.Response(ok, 200),
    ]);
    await s.client.query('q');
    expect(s.asked, ['a.test', 'b.test']);
  });

  test('alle besetzt: warten, länger warten, dann Fehlermeldung', () async {
    final s = setup(List.filled(6, http.Response('busy', 429)));
    await expectLater(s.client.query('q'), throwsA(isA<OverpassException>()));
    expect(s.asked, hasLength(6)); // 3 Runden à 2 Server
    expect(s.waited, [const Duration(seconds: 5), const Duration(seconds: 10)]);
  });

  group('ohne Internet', () {
    OverpassClient failing(Object error, List<Duration> waited) =>
        OverpassClient(
          client: MockClient((_) async => throw error),
          servers: const ['https://a.test/api', 'https://b.test/api'],
          wait: (d) async => waited.add(d),
        );

    test('kein Server erreichbar: sofort "Keine Verbindung"', () async {
      final waited = <Duration>[];
      final client = failing(http.ClientException('offline'), waited);
      await expectLater(
        client.query('q'),
        throwsA(
          isA<OverpassException>().having(
            (e) => e.message,
            'message',
            OverpassClient.offlineMessage,
          ),
        ),
      );
      expect(waited, isEmpty); // kein Warten ohne Internet
    });

    test('Zertifikatsfehler (WLAN mit Anmeldeseite) zählt auch', () async {
      final client = failing(const HandshakeException('portal'), []);
      await expectLater(
        client.query('q'),
        throwsA(
          isA<OverpassException>().having(
            (e) => e.message,
            'message',
            OverpassClient.offlineMessage,
          ),
        ),
      );
    });
  });

  test('200 mit JSON ohne "elements" zählt als Fehler', () async {
    final s = setup([http.Response('{}', 200), http.Response(ok, 200)]);
    await s.client.query('q');
    expect(s.asked, ['a.test', 'b.test']);
  });

  test('Server erreichbar, aber nie Daten: Meldung über die Server', () async {
    final s = setup(List.filled(6, http.Response('busy', 429)));
    await expectLater(
      s.client.query('q'),
      throwsA(
        isA<OverpassException>().having(
          (e) => e.message,
          'message',
          OverpassClient.serverMessage,
        ),
      ),
    );
  });

  test('Abfrage enthält die Umrisse der Anlage', () {
    final q = courseDetailsQuery(['way/164019638', 'relation/42']);
    expect(q, contains('way(164019638);relation(42);'));
    expect(q, contains('nwr(area.a)["highway"]'));
  });
}
