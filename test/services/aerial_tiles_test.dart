import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/services/aerial_tiles.dart';

/// Kleines PNG (4×4 Pixel, grün), wie es ein Kachelserver liefern würde.
Future<Uint8List> greenPng() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xFF2E7D32), ui.BlendMode.src);
  final image = await recorder.endRecording().toImage(4, 4);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

class FakeSource implements TileSource {
  FakeSource(this.bytes);

  final Uint8List? bytes;
  final requests = <TileKey>[];

  @override
  Future<Uint8List?> fetch(TileKey key) async {
    requests.add(key);
    return bytes;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const moossee = GeoPoint(47.0268, 7.4534);

  group('Kachel-Mathematik', () {
    test('Kachel über dem Moossee (nachgerechnet)', () {
      expect(TileKey.at(moossee, 18), const TileKey(18, 136499, 92174));
      expect(TileKey.at(moossee, 12), const TileKey(12, 2132, 1440));
    });

    test('Ecke einer Kachel liegt nordwestlich vom Punkt', () {
      final c = TileKey.corner(18, 136499, 92174);
      expect(c.lat, closeTo(47.027078, 1e-6));
      expect(c.lon, closeTo(7.452850, 1e-6));
      // Und die Ecke gehört wieder zu dieser Kachel.
      final inside = GeoPoint(c.lat - 1e-7, c.lon + 1e-7);
      expect(TileKey.at(inside, 18), const TileKey(18, 136499, 92174));
    });

    test('Zoomstufe passend zur Auflösung, begrenzt', () {
      // 3 Pixel pro Meter, 3-fache Bildschirmdichte: ca. 11 cm pro Pixel.
      expect(zoomFor(pixelsPerMeter: 3, latitude: 47, devicePixelRatio: 3), 20);
      expect(zoomFor(pixelsPerMeter: 0.4, latitude: 47), 15); // 2.5 m/px
      expect(
        zoomFor(pixelsPerMeter: 50, latitude: 47, devicePixelRatio: 3),
        20,
      );
      expect(zoomFor(pixelsPerMeter: 0.0001, latitude: 47), 12);
      // Karte noch ohne Grösse: kein Absturz.
      expect(zoomFor(pixelsPerMeter: 0, latitude: 47), 12);
    });

    test('Kacheln, die ein Gebiet abdecken', () {
      final c = TileKey.corner(18, 136499, 92174);
      final se = TileKey.corner(18, 136501, 92176); // 2 Kacheln weiter
      final keys = tilesCovering([
        GeoPoint(c.lat - 1e-6, c.lon + 1e-6),
        GeoPoint(se.lat + 1e-6, se.lon - 1e-6),
      ], 18);
      expect(keys, hasLength(4)); // 2 × 2
      expect(keys, contains(const TileKey(18, 136500, 92175)));
    });

    test('URL von swisstopo', () {
      expect(
        SwisstopoTileSource.urlFor(const TileKey(18, 136499, 92174)).toString(),
        'https://wmts.geo.admin.ch/1.0.0/ch.swisstopo.swissimage/default/'
        'current/3857/18/136499/92174.jpeg',
      );
    });
  });

  group('AerialTiles', () {
    test('lädt einmal, meldet sich, liefert danach das Bild', () async {
      final source = FakeSource(await greenPng());
      final tiles = AerialTiles(source);
      addTearDown(tiles.dispose);
      var notified = 0;
      // Das Dekodieren des Bilds läuft echt asynchron und dauert unter Last
      // unterschiedlich lang: auf die Meldung warten statt auf eine feste
      // Anzahl Ereignisse.
      final loaded = Completer<void>();
      tiles.addListener(() {
        notified++;
        if (!loaded.isCompleted) loaded.complete();
      });
      const key = TileKey(18, 1, 2);

      expect(tiles.image(key), isNull); // noch nicht da
      expect(tiles.image(key), isNull); // lädt schon, nicht doppelt
      await loaded.future.timeout(const Duration(seconds: 10));
      await pumpEventQueue();

      expect(notified, 1);
      expect(tiles.image(key)?.width, 4);
      expect(source.requests, [key]);
    });

    test('fehlende Kachel wird nicht immer wieder geladen', () async {
      final source = FakeSource(null);
      final tiles = AerialTiles(source);
      addTearDown(tiles.dispose);
      const key = TileKey(18, 1, 2);
      tiles.image(key);
      await pumpEventQueue();
      expect(tiles.image(key), isNull);
      await pumpEventQueue();
      expect(source.requests, hasLength(1));
    });

    // Kein Empfang auf dem Platz: Kommt das Netz zurück, soll das Luftbild
    // ohne Neustart der App wieder erscheinen.
    test('fehlende Kachel wird nach 30 Sekunden nochmals versucht', () async {
      final source = FakeSource(null);
      var now = DateTime(2026, 12, 16, 10);
      final tiles = AerialTiles(source, now: () => now);
      addTearDown(tiles.dispose);
      const key = TileKey(18, 1, 2);
      tiles.image(key);
      await pumpEventQueue();

      now = now.add(const Duration(seconds: 29));
      tiles.image(key);
      await pumpEventQueue();
      expect(source.requests, hasLength(1));

      now = now.add(const Duration(seconds: 1));
      tiles.image(key);
      await pumpEventQueue();
      expect(source.requests, hasLength(2));
    });

    test('hält höchstens capacity Bilder, die ältesten fliegen raus', () async {
      final tiles = AerialTiles(FakeSource(await greenPng()), capacity: 2);
      addTearDown(tiles.dispose);
      for (var i = 0; i < 3; i++) {
        tiles.image(TileKey(18, i, 0));
        await pumpEventQueue();
      }
      // Kachel 0 ist raus und wird neu angefragt.
      expect(tiles.image(const TileKey(18, 0, 0)), isNull);
      expect(tiles.image(const TileKey(18, 2, 0)), isNotNull);
    });

    test('swisstopo: 404 = keine Kachel, 200 = Bytes', () async {
      final client = MockClient(
        (request) async => request.url.path.contains('/1/')
            ? http.Response.bytes([1, 2, 3], 200)
            : http.Response('', 404),
      );
      final source = SwisstopoTileSource(client: client);
      expect(await source.fetch(const TileKey(18, 1, 2)), [1, 2, 3]);
      expect(await source.fetch(const TileKey(18, 5, 2)), isNull);
    });
  });
}
