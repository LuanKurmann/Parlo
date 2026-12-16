import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/geo_point.dart';

/// Eine Kachel im Web-Mercator-Raster ("Slippy Map"): Zoomstufe [z],
/// Spalte [x] (von West nach Ost), Zeile [y] (von Nord nach Süd).
///
/// Auf Stufe z ist die Welt in 2^z × 2^z Kacheln zu je 256 Pixeln geteilt.
@immutable
class TileKey {
  const TileKey(this.z, this.x, this.y);

  /// Die Kachel, in der [p] liegt.
  factory TileKey.at(GeoPoint p, int z) {
    final n = 1 << z;
    final lat = p.lat * pi / 180;
    final x = ((p.lon + 180) / 360 * n).floor();
    final y = ((1 - log(tan(lat) + 1 / cos(lat)) / pi) / 2 * n).floor();
    return TileKey(z, x, y);
  }

  final int z;
  final int x;
  final int y;

  /// Nordwest-Ecke der Kachel [x]/[y] (auch für x+1 bzw. y+1 nutzbar,
  /// dann ist es die Ecke der Nachbarkachel = Nordost bzw. Südwest).
  static GeoPoint corner(int z, int x, int y) {
    final n = 1 << z;
    final lon = x / n * 360 - 180;
    final lat = atan(_sinh(pi * (1 - 2 * y / n))) * 180 / pi;
    return GeoPoint(lat, lon);
  }

  static double _sinh(double v) => (exp(v) - exp(-v)) / 2;

  @override
  bool operator ==(Object other) =>
      other is TileKey && other.z == z && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);

  @override
  String toString() => '$z/$x/$y';
}

/// Zoomstufe, bei der ein Kachelpixel ungefähr ein Bildschirmpixel ist.
///
/// [pixelsPerMeter] in logischen Pixeln (wie die Karte rechnet),
/// [devicePixelRatio] = echte Pixel pro logischem Pixel (z. B. 3).
int zoomFor({
  required double pixelsPerMeter,
  required double latitude,
  double devicePixelRatio = 1,
  int minZoom = 12,
  int maxZoom = 20,
}) {
  // Meter pro Kachelpixel auf Stufe 0 am Äquator: Erdumfang / 256.
  const metersPerPixelZ0 = 156543.03392;
  // Karte noch ohne Grösse (0 Pixel pro Meter): log(0) wäre -unendlich,
  // und round() darauf stürzt ab.
  if (!(pixelsPerMeter > 0) || !(devicePixelRatio > 0)) return minZoom;
  final wanted = 1 / (pixelsPerMeter * devicePixelRatio);
  final z = log(metersPerPixelZ0 * cos(latitude * pi / 180) / wanted) / ln2;
  return z.round().clamp(minZoom, maxZoom);
}

/// Alle Kacheln auf Stufe [z], die das Gebiet zwischen den Punkten
/// [area] berühren (z. B. die vier Ecken des Bildschirms).
List<TileKey> tilesCovering(List<GeoPoint> area, int z) {
  final keys = [for (final p in area) TileKey.at(p, z)];
  final xs = keys.map((k) => k.x), ys = keys.map((k) => k.y);
  return [
    for (var x = xs.reduce(min); x <= xs.reduce(max); x++)
      for (var y = ys.reduce(min); y <= ys.reduce(max); y++) TileKey(z, x, y),
  ];
}

/// Holt die Bytes einer Kachel. Eigenes Interface, damit Tests ohne
/// Internet auskommen.
abstract interface class TileSource {
  /// null = keine Kachel (z. B. ausserhalb der Schweiz oder offline).
  Future<Uint8List?> fetch(TileKey key);
}

/// Luftbilder SWISSIMAGE von swisstopo (frei nutzbar mit Quellenangabe
/// "© swisstopo"). Deckt nur die Schweiz und Liechtenstein ab.
class SwisstopoTileSource implements TileSource {
  SwisstopoTileSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Erkennbar machen, wer die Kacheln abruft (gute Sitte bei
  /// öffentlichen Diensten).
  static const userAgent =
      'Parlo/1.0 (Golf-App; +https://github.com/LuanKurmann/Parlo)';

  static Uri urlFor(TileKey k) => Uri.parse(
    'https://wmts.geo.admin.ch/1.0.0/ch.swisstopo.swissimage/default/'
    'current/3857/${k.z}/${k.x}/${k.y}.jpeg',
  );

  @override
  Future<Uint8List?> fetch(TileKey key) async {
    try {
      final response = await _client
          .get(urlFor(key), headers: const {'User-Agent': userAgent})
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200 ? response.bodyBytes : null;
    } on Exception {
      return null;
    }
  }
}

/// Lädt Kacheln und hält die zuletzt gebrauchten als fertige Bilder im
/// Speicher. Meldet sich (ChangeNotifier), sobald eine neue Kachel da ist,
/// damit die Karte neu zeichnet.
class AerialTiles extends ChangeNotifier {
  AerialTiles(this._source, {this.capacity = 200, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final TileSource _source;

  /// Uhr, in Tests ersetzbar.
  final DateTime Function() _now;

  /// So lange nach einem Fehlschlag (z. B. kein Empfang auf dem Platz)
  /// wird eine Kachel nicht nochmals angefragt.
  static const retryAfter = Duration(seconds: 30);

  /// So viele Bilder bleiben höchstens im Speicher (je ca. 256 KB).
  final int capacity;

  // Eine Map in Dart merkt sich die Reihenfolge des Einfügens: vorne die
  // am längsten nicht gebrauchte Kachel. Das nennt man "LRU-Cache"
  // (least recently used).
  final _images = <TileKey, ui.Image>{};
  final _loading = <TileKey>{};

  /// Gescheiterte Kacheln und wann.
  final _failed = <TileKey, DateTime>{};
  bool _disposed = false;

  /// Das Bild der Kachel, falls schon geladen. Sonst null, und das Laden
  /// wird angestossen.
  ui.Image? image(TileKey key) {
    final image = _images.remove(key);
    if (image != null) {
      _images[key] = image; // ans Ende: zuletzt gebraucht
      return image;
    }
    final failedAt = _failed[key];
    final retry = failedAt == null || _now().difference(failedAt) >= retryAfter;
    if (!_loading.contains(key) && retry) {
      unawaited(_load(key));
    }
    return null;
  }

  /// Das Bild, falls schon im Speicher, ohne etwas nachzuladen. Für
  /// Platzhalter: die gröbere Kachel, solange die feine noch lädt.
  ui.Image? cached(TileKey key) => _images[key];

  Future<void> _load(TileKey key) async {
    _loading.add(key);
    final bytes = await _source.fetch(key);
    ui.Image? image;
    if (bytes != null) {
      try {
        final codec = await ui.instantiateImageCodec(bytes);
        image = (await codec.getNextFrame()).image;
      } on Exception {
        image = null;
      }
    }
    _loading.remove(key);
    if (_disposed) {
      image?.dispose();
      return;
    }
    if (image == null) {
      _failed[key] = _now();
      return;
    }
    _failed.remove(key);
    _images[key] = image;
    while (_images.length > capacity) {
      final oldest = _images.keys.first;
      _images.remove(oldest)!.dispose();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    super.dispose();
  }
}
