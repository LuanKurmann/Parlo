import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../services/aerial_tiles.dart';
import '../theme/app_colors.dart';
import 'hole_projection.dart';
import 'map_painting.dart';

// Bausteine fürs Luftbild, gebraucht von der Lochkarte und vom
// Platz-Editor.

/// Die gezeichneten Flächen (Fairway, Wasser, Wald …) als Grundlage unter
/// dem Luftbild. Wo eine Kachel fehlt, etwa ohne Empfang auf dem Platz,
/// sieht man so die Karte statt einer leeren Fläche.
class FeaturesPainter extends CustomPainter {
  FeaturesPainter(this.features, this.projection);

  final List<MapFeature> features;
  final HoleProjection projection;

  @override
  void paint(Canvas canvas, Size size) => paintFeatures(
    canvas,
    features,
    projection.toScreen,
    projection.pixelsPerMeter,
  );

  @override
  bool shouldRepaint(FeaturesPainter old) =>
      old.features != features || old.projection != projection;
}

/// Luftbild aus Kacheln. Die Karte ist gedreht (Spielrichtung oben), die
/// Kacheln sind nach Norden ausgerichtet: Jede Kachel wird deshalb mit
/// einer eigenen Transformation (drehen, skalieren, verschieben) an ihre
/// Ecken gelegt.
class AerialPainter extends CustomPainter {
  AerialPainter(this.tiles, this.projection, this.devicePixelRatio)
    : super(repaint: tiles);

  final AerialTiles tiles;
  final HoleProjection projection;
  final double devicePixelRatio;

  /// Mehr Kacheln auf einmal wären zu viel (Speicher, Datenvolumen).
  static const _maxTiles = 60;

  @override
  void paint(Canvas canvas, Size size) {
    final area = [
      projection.toGeo(Offset.zero),
      projection.toGeo(Offset(size.width, 0)),
      projection.toGeo(Offset(0, size.height)),
      projection.toGeo(Offset(size.width, size.height)),
    ];
    var z = zoomFor(
      pixelsPerMeter: projection.pixelsPerMeter,
      latitude: area.first.lat,
      devicePixelRatio: devicePixelRatio,
    );
    var keys = tilesCovering(area, z);
    while (keys.length > _maxTiles && z > 12) {
      keys = tilesCovering(area, --z);
    }
    final paint = Paint()..filterQuality = FilterQuality.medium;
    for (final key in keys) {
      final image = tiles.image(key);
      if (image != null) {
        _drawTile(
          canvas,
          key,
          image,
          const Rect.fromLTWH(0, 0, 256, 256),
          paint,
        );
        continue;
      }
      // Noch nicht da: das passende Viertel der gröberen Kachel.
      final parent = TileKey(key.z - 1, key.x >> 1, key.y >> 1);
      final coarse = tiles.cached(parent);
      if (coarse != null) {
        final src = Rect.fromLTWH(
          (key.x & 1) * 128.0,
          (key.y & 1) * 128.0,
          128,
          128,
        );
        _drawTile(canvas, key, coarse, src, paint);
      }
    }
  }

  void _drawTile(
    Canvas canvas,
    TileKey key,
    ui.Image image,
    Rect src,
    Paint paint,
  ) {
    final a = projection.toScreen(TileKey.corner(key.z, key.x, key.y));
    final b = projection.toScreen(TileKey.corner(key.z, key.x + 1, key.y));
    final c = projection.toScreen(TileKey.corner(key.z, key.x, key.y + 1));
    // Abbildung Kachelpixel (0..256) -> Bildschirm: u und v sind die
    // Bildschirm-Richtungen eines Kachelpixels nach rechts und nach unten.
    final u = (b - a) / 256, v = (c - a) / 256;
    canvas.save();
    canvas.transform(
      Float64List.fromList([
        u.dx, u.dy, 0, 0, //
        v.dx, v.dy, 0, 0, //
        0, 0, 1, 0, //
        a.dx, a.dy, 0, 1,
      ]),
    );
    // Einen halben Pixel grösser: keine feinen Spalten zwischen Kacheln.
    canvas.drawImageRect(
      image,
      src,
      const Rect.fromLTWH(-0.5, -0.5, 257, 257),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(AerialPainter old) =>
      old.tiles != tiles ||
      old.projection != projection ||
      old.devicePixelRatio != devicePixelRatio;
}

/// Quellenangabe auf einer Karte, Pflicht bei beiden Quellen: Die
/// gezeichnete Karte, die Löcher und die Grüns stammen aus OpenStreetMap
/// (ODbL), das Luftbild von swisstopo.
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key, required this.aerial});

  /// Luftbild sichtbar: dann zusätzlich swisstopo.
  final bool aerial;

  @override
  Widget build(BuildContext context) {
    // Semantics(container: true): eigener Eintrag für Screenreader, sonst
    // verschmilzt die Angabe mit dem Bild der Karte.
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          aerial ? '© swisstopo · © OpenStreetMap' : '© OpenStreetMap',
          semanticsLabel: aerial
              ? 'Luftbild: swisstopo. Karte: OpenStreetMap-Mitwirkende'
              : 'Karte: OpenStreetMap-Mitwirkende',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Runder Knopf: zwischen Karte und Luftbild umschalten.
class MapLayerButton extends StatelessWidget {
  const MapLayerButton({
    super.key,
    required this.aerial,
    required this.onPressed,
  });

  final bool aerial;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Eigener Eintrag, sonst verschmilzt der Name mit "Karte von Loch …".
      container: true,
      label: aerial ? 'Gezeichnete Karte zeigen' : 'Luftbild zeigen',
      button: true,
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              aerial ? Icons.map_rounded : Icons.satellite_alt_rounded,
              color: AppColors.text,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
