import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';
import '../models/settings.dart';
import '../models/shot.dart';
import '../services/aerial_tiles.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import 'hole_projection.dart';
import 'map_painting.dart';

/// Weiter als das vom Grün entfernt zählt eine Position nicht als "auf
/// diesem Loch" (z. B. zu Hause oder auf einem anderen Loch).
bool isOnHole(GeoPoint position, CourseHole hole) =>
    position.distanceTo(hole.green) <= 1000;

/// Wo der Ball liegt: Ende des letzten Schlags, sonst der Abschlag.
GeoPoint ballPosition(CourseHole hole, List<Shot> shots) =>
    shots.isEmpty ? hole.tee : shots.last.to;

/// Der Rest des Lochs ab [from]: [from] selbst und alle Punkte der
/// Spiellinie, die näher am Grün liegen, bis zum Grün.
List<GeoPoint> remainingLine(CourseHole hole, GeoPoint from) {
  final left = from.distanceTo(hole.green);
  final ahead = [
    for (final p in hole.line.skip(1))
      if (p.distanceTo(hole.green) < left) p,
  ];
  return [from, if (ahead.isEmpty) hole.green else ...ahead];
}

/// Karte eines Lochs mit allen Elementen aus OpenStreetMap, den erfassten
/// Schlägen und (falls bekannt) der eigenen Position.
///
/// Gezeigt wird der Rest des Lochs, vom Ball bis zum Grün, in Spielrichtung
/// nach oben. Nach jedem Schlag zoomt die Karte also näher heran. Mit zwei
/// Fingern zoomen, mit einem verschieben; "Übersicht" setzt das zurück.
///
/// Antippen setzt ein Ziel; darunter steht die Distanz zum Ziel und vom
/// Ziel bis zum Grün. Nochmals aufs Ziel tippen entfernt es.
///
/// Das Ziel gehört dem Aufrufer ([target], [onTargetChanged]): Er braucht
/// es für "Ball liegt hier". Man nennt so ein Widget "kontrolliert" (wie
/// ein Textfeld mit Controller).
class HoleMap extends StatefulWidget {
  const HoleMap({
    super.key,
    required this.course,
    required this.hole,
    required this.onTargetChanged,
    this.target,
    this.shots = const [],
    this.position,
    this.unit = DistanceUnit.meters,
    this.overlay,
    this.aerialTiles,
    this.aerial = false,
    this.onAerialChanged,
  });

  final CourseDetails course;

  /// Muss eine Spiellinie haben ([CourseHole.hasLine]).
  final CourseHole hole;
  final GeoPoint? target;
  final ValueChanged<GeoPoint?> onTargetChanged;
  final List<Shot> shots;
  final GeoPoint? position;
  final DistanceUnit unit;

  /// Schwebt unten links über der Karte (z. B. Pfiffs Kommentar).
  final Widget? overlay;

  /// Luftbild-Kacheln. null = kein Luftbild, auch kein Umschaltknopf.
  final AerialTiles? aerialTiles;

  /// Luftbild statt gezeichneter Karte (gehört wie [target] dem Aufrufer).
  final bool aerial;
  final ValueChanged<bool>? onAerialChanged;

  /// So viele Meter zeigt die Karte mindestens (Breite und Höhe).
  static const minSpanMeters = 150.0;

  @override
  State<HoleMap> createState() => _HoleMapState();
}

class _HoleMapState extends State<HoleMap> {
  // Fingerzoom: Bildschirm-Punkt = Punkt der Grundkarte * _zoom + _shift.
  double _zoom = 1;
  Offset _shift = Offset.zero;

  // Stand beim Beginn der Zwei-Finger-Geste.
  double _startZoom = 1;
  Offset _startShift = Offset.zero;
  Offset _startFocal = Offset.zero;

  bool get _isZoomed => _zoom != 1 || _shift != Offset.zero;

  @override
  void didUpdateWidget(HoleMap old) {
    super.didUpdateWidget(old);
    // Neues Loch oder der Ball liegt woanders: Die Grundkarte passt sich
    // neu ein, ein eigener Zoom ergibt dann keinen Sinn mehr.
    if (old.hole != widget.hole || old.shots.length != widget.shots.length) {
      _resetZoom();
    }
  }

  void _resetZoom() {
    _zoom = 1;
    _shift = Offset.zero;
  }

  /// Eigene Position, falls auf diesem Loch.
  GeoPoint? get _player {
    final p = widget.position;
    return p != null && isOnHole(p, widget.hole) ? p : null;
  }

  void _tap(Offset local, HoleProjection projection) {
    final target = widget.target;
    // Nahe beim bisherigen Ziel getippt: Ziel weg.
    if (target != null && (projection.toScreen(target) - local).distance < 24) {
      widget.onTargetChanged(null);
    } else {
      widget.onTargetChanged(projection.toGeo(local));
    }
  }

  void _scaleStart(ScaleStartDetails d) {
    _startZoom = _zoom;
    _startShift = _shift;
    _startFocal = d.localFocalPoint;
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    setState(() {
      // Kleiner als 0.5 (halb so gross wie die Grundkarte) ergibt keinen
      // Sinn, grösser als 6-fach wird unscharf und unpraktisch.
      _zoom = (_startZoom * d.scale).clamp(0.5, 6.0);
      // Der Punkt der Grundkarte, der beim Start unter den Fingern lag,
      // bleibt unter den Fingern (auch wenn sie sich bewegen = verschieben).
      final anchor = (_startFocal - _startShift) / _startZoom;
      _shift = d.localFocalPoint - anchor * _zoom;
    });
  }

  String get _note {
    final target = widget.target;
    final shots = widget.shots;
    if (target == null) {
      return switch (shots.where((s) => !s.isDrop).length) {
        0 => 'Tippe, wo dein Ball liegt, oder orte ihn per GPS.',
        1 => '1 Schlag erfasst. Tippe, wo der Ball jetzt liegt.',
        final n => '$n Schläge erfasst. Tippe, wo der Ball jetzt liegt.',
      };
    }
    final player = _player;
    final from = player ?? ballPosition(widget.hole, shots);
    String fmt(double m) => formatDistance(m.round(), widget.unit);
    final text =
        '${fmt(from.distanceTo(target))} zum Ziel, danach '
        '${fmt(target.distanceTo(widget.hole.green))} bis Grün.';
    return player == null && shots.isEmpty ? 'Vom Abschlag: $text' : text;
  }

  @override
  Widget build(BuildContext context) {
    final hole = widget.hole;
    final player = _player;
    final ball = ballPosition(hole, widget.shots);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Semantics(
            label: 'Karte von Loch ${hole.number}',
            image: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: ColoredBox(
                color: mapGrass,
                // LayoutBuilder verrät die verfügbare Grösse schon beim
                // Bauen. Die Projektion brauchen alle Ebenen und das Tippen.
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final projection = HoleProjection.fit(
                      line: remainingLine(hole, ball),
                      size: constraints.biggest,
                      topPadding: 38, // Fahne
                      minSpanMeters: HoleMap.minSpanMeters,
                    ).zoomed(_zoom, _shift);
                    final tiles = widget.aerialTiles;
                    final aerial = widget.aerial && tiles != null;
                    return GestureDetector(
                      // onTapUp liefert die Stelle; localPosition ist
                      // relativ zur Karte, nicht zum Bildschirm. Tippen und
                      // Zoomen vertragen sich: Ein Tippen ohne Bewegung ist
                      // keine Zoom-Geste.
                      onTapUp: (d) => _tap(d.localPosition, projection),
                      onScaleStart: _scaleStart,
                      onScaleUpdate: _scaleUpdate,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Ebene 0: Luftbild. Zeichnet neu, sobald eine
                          // Kachel geladen ist (repaint: tiles).
                          if (aerial)
                            RepaintBoundary(
                              child: CustomPaint(
                                painter: _AerialPainter(
                                  tiles,
                                  projection,
                                  MediaQuery.devicePixelRatioOf(context),
                                ),
                              ),
                            ),
                          // Ebene 1: Platz. Ändert sich nur, wenn sich die
                          // Karte bewegt (Lochwechsel, Schlag, Zoom). Auf
                          // dem Luftbild nur Linie, Abschlag und Fahne.
                          RepaintBoundary(
                            child: CustomPaint(
                              painter: _HolePainter(
                                widget.course,
                                hole,
                                projection,
                                drawFeatures: !aerial,
                              ),
                            ),
                          ),
                          // Ebene 2: Schläge, Ziel, Position.
                          CustomPaint(
                            painter: _OverlayPainter(
                              projection: projection,
                              shots: widget.shots,
                              player: player,
                              start: player ?? ball,
                              target: widget.target,
                              green: hole.green,
                            ),
                          ),
                          if (aerial)
                            // Links unten: Oben in der Mitte steht meist
                            // die Fahne. Pfiffs Blase darf sie kurz verdecken.
                            Positioned(
                              left: 8,
                              bottom: 8,
                              child: Semantics(
                                container: true,
                                child: const _Attribution(),
                              ),
                            ),
                          if (widget.overlay case final overlay?)
                            Positioned(
                              left: 8,
                              bottom: 8,
                              // Platz lassen für die Knöpfe rechts unten.
                              right:
                                  (_isZoomed ? 122 : 0) +
                                  (tiles != null ? 60 : 8),
                              child: Align(
                                alignment: Alignment.bottomLeft,
                                child: overlay,
                              ),
                            ),
                          if (tiles != null)
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: _LayerButton(
                                aerial: aerial,
                                onPressed: () =>
                                    widget.onAerialChanged?.call(!aerial),
                              ),
                            ),
                          if (_isZoomed)
                            Positioned(
                              right: tiles != null ? 60 : 8,
                              bottom: 8,
                              child: FilledButton.icon(
                                onPressed: () => setState(_resetZoom),
                                icon: const Icon(
                                  Icons.zoom_out_map_rounded,
                                  size: 18,
                                ),
                                label: const Text('Übersicht'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.text,
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            _note,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _HolePainter extends CustomPainter {
  _HolePainter(
    this.course,
    this.hole,
    this.projection, {
    this.drawFeatures = true,
  });

  final CourseDetails course;
  final CourseHole hole;
  final HoleProjection projection;

  /// false = Luftbild darunter: keine gezeichneten Flächen.
  final bool drawFeatures;

  @override
  void paint(Canvas canvas, Size size) {
    final toScreen = projection.toScreen;
    if (drawFeatures) {
      paintFeatures(
        canvas,
        course.features,
        toScreen,
        projection.pixelsPerMeter,
      );
    }

    // Spiellinie gestrichelt.
    final line = pathThrough(hole.line, toScreen);
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final metric in line.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 2), dash);
      }
    }

    paintTee(canvas, toScreen(hole.tee));
    paintFlag(canvas, toScreen(hole.green));
  }

  @override
  bool shouldRepaint(_HolePainter old) =>
      old.course != course ||
      old.hole != hole ||
      old.projection != projection ||
      old.drawFeatures != drawFeatures;
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.projection,
    required this.shots,
    required this.player,
    required this.start,
    required this.target,
    required this.green,
  });

  final HoleProjection projection;
  final List<Shot> shots;
  final GeoPoint? player;

  /// Anfang der Ziel-Linie (Position oder Abschlag).
  final GeoPoint start;
  final GeoPoint? target;
  final GeoPoint green;

  @override
  void paint(Canvas canvas, Size size) {
    // Erfasste Schläge: dunkelgrüne Linien, Punkte an den Landestellen.
    if (shots.isNotEmpty) {
      final trail = Paint()
        ..color = const Color(0xFF0B5D2E).withValues(alpha: 0.85)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (final shot in shots) {
        final a = projection.toScreen(shot.from);
        final b = projection.toScreen(shot.to);
        // Drop: gestrichelt in Rot, der Ball wurde getragen, nicht gespielt.
        if (shot.isDrop) {
          _dashed(canvas, a, b, 1, color: AppColors.danger);
        } else {
          canvas.drawLine(a, b, trail);
        }
      }
      for (final shot in shots) {
        final p = projection.toScreen(shot.to);
        final ring = shot.isDrop ? AppColors.danger : const Color(0xFF0B5D2E);
        canvas.drawCircle(p, shot.isDrop ? 6 : 5, Paint()..color = ring);
        canvas.drawCircle(p, 3, Paint()..color = Colors.white);
      }
    }

    final target = this.target;
    if (target != null) {
      final t = projection.toScreen(target);
      _dashed(canvas, projection.toScreen(start), t, 1);
      _dashed(canvas, t, projection.toScreen(green), 0.6);
      canvas.drawCircle(
        t,
        11,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(t, 3.5, Paint()..color = Colors.white);
    }

    final player = this.player;
    if (player == null) return;
    final p = projection.toScreen(player);
    if (!(Offset.zero & size).inflate(8).contains(p)) return;
    canvas.drawCircle(p, 13, Paint()..color = const Color(0x332F7BF6));
    canvas.drawCircle(p, 8, Paint()..color = Colors.white);
    canvas.drawCircle(p, 5.5, Paint()..color = const Color(0xFF2F7BF6));
  }

  /// Gestrichelte Linie von [a] nach [b], standardmässig weiss.
  void _dashed(
    Canvas canvas,
    Offset a,
    Offset b,
    double opacity, {
    Color color = Colors.white,
  }) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final length = (b - a).distance;
    if (length == 0) return;
    final step = (b - a) / length;
    for (var d = 0.0; d < length; d += 9) {
      canvas.drawLine(a + step * d, a + step * min(d + 2, length), paint);
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.shots != shots ||
      old.player != player ||
      old.target != target ||
      old.start != start ||
      old.projection != projection;
}

/// Dunkle Kontur und Schatten: hebt Markierungen von Gras und Luftbild ab.
const _ink = Color(0xFF0F1F17);

/// Abschlag: dunkles, weiss umrandetes Schild mit "T". Gut sichtbar auf
/// hellem und dunklem Grund.
void paintTee(Canvas canvas, Offset at) {
  final rect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: at, width: 26, height: 18),
    const Radius.circular(6),
  );
  canvas.drawShadow(Path()..addRRect(rect), Colors.black, 3, false);
  canvas.drawRRect(rect, Paint()..color = _ink);
  canvas.drawRRect(
    rect,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5,
  );
  final text = TextPainter(
    text: const TextSpan(
      text: 'T',
      style: TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, at - Offset(text.width / 2, text.height / 2));
}

/// Fahne: weisse Stange mit dunkler Kontur, Limetten-Fahne, Loch als
/// weisser Punkt. Steht 34 px über dem Loch.
void paintFlag(Canvas canvas, Offset pin) {
  const height = 34.0;
  final top = pin.translate(0, -height);
  final flag = Path()
    ..moveTo(top.dx, top.dy)
    ..lineTo(top.dx + 20, top.dy + 7)
    ..lineTo(top.dx, top.dy + 14)
    ..close();
  canvas.drawShadow(
    Path()
      ..addPath(flag, Offset.zero)
      ..addRect(Rect.fromLTRB(pin.dx - 1, top.dy, pin.dx + 1, pin.dy)),
    Colors.black,
    3,
    false,
  );
  // Stange: erst dick dunkel, darüber dünner weiss = Kontur.
  canvas.drawLine(
    pin,
    top,
    Paint()
      ..color = _ink
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    pin,
    top,
    Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawPath(flag, Paint()..color = const Color(0xFFC6F26B));
  canvas.drawPath(
    flag,
    Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round,
  );
  canvas.drawCircle(pin, 5.5, Paint()..color = _ink);
  canvas.drawCircle(pin, 3.5, Paint()..color = Colors.white);
}

/// Luftbild aus Kacheln. Die Karte ist gedreht (Spielrichtung oben), die
/// Kacheln sind nach Norden ausgerichtet: Jede Kachel wird deshalb mit
/// einer eigenen Transformation (drehen, skalieren, verschieben) an ihre
/// Ecken gelegt.
class _AerialPainter extends CustomPainter {
  _AerialPainter(this.tiles, this.projection, this.devicePixelRatio)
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
  bool shouldRepaint(_AerialPainter old) =>
      old.tiles != tiles ||
      old.projection != projection ||
      old.devicePixelRatio != devicePixelRatio;
}

/// Quellenangabe, Pflicht bei swisstopo-Daten.
class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        '© swisstopo',
        semanticsLabel: 'Luftbild: swisstopo',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Runder Knopf: zwischen Karte und Luftbild umschalten.
class _LayerButton extends StatelessWidget {
  const _LayerButton({required this.aerial, required this.onPressed});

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
