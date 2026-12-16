import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';
import '../models/settings.dart';
import '../services/aerial_tiles.dart';
import '../utils/format.dart';
import '../widgets/aerial_layer.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/hole_map.dart' show paintFlag, paintTee;
import '../widgets/hole_projection.dart';
import '../widgets/map_painting.dart';

/// Öffnet den Platz-Editor für ein Loch. Gibt die neue Spiellinie
/// [Abschlag, Grün] zurück, oder null, wenn man ohne Übernehmen zurückgeht.
Future<List<GeoPoint>?> showHolePlacement(
  BuildContext context, {
  required int number,
  required CourseDetails course,
  required List<GeoPoint> area,
  List<GeoPoint> line = const [],
  List<CourseHole> others = const [],
  DistanceUnit unit = DistanceUnit.meters,
  AerialTiles? aerialTiles,
  bool aerial = false,
  ValueChanged<bool>? onAerialChanged,
}) => Navigator.of(context).push(
  MaterialPageRoute<List<GeoPoint>>(
    builder: (_) => HolePlacementScreen(
      number: number,
      course: course,
      area: area,
      line: line,
      others: others,
      unit: unit,
      aerialTiles: aerialTiles,
      aerial: aerial,
      onAerialChanged: onAerialChanged,
    ),
  ),
);

/// Platz-Editor: Abschlag und Grün eines Lochs auf der Karte antippen.
///
/// Die Karte zeigt die ganze Anlage mit Norden oben, wie eine Landkarte.
/// Verschieben und zoomen geht mit zwei Fingern (oder einem zum
/// Verschieben, sobald er sich bewegt).
class HolePlacementScreen extends StatefulWidget {
  const HolePlacementScreen({
    super.key,
    required this.number,
    required this.course,
    required this.area,
    this.line = const [],
    this.others = const [],
    this.unit = DistanceUnit.meters,
    this.aerialTiles,
    this.aerial = false,
    this.onAerialChanged,
  });

  final int number;
  final CourseDetails course;

  /// Was die Karte am Anfang zeigt (z. B. Umrisse und Löcher der Anlage).
  final List<GeoPoint> area;

  /// Bisherige Spiellinie des Lochs, leer = noch keine.
  final List<GeoPoint> line;

  /// Die anderen Löcher des Platzes, zur Orientierung blass gezeichnet.
  final List<CourseHole> others;
  final DistanceUnit unit;
  final AerialTiles? aerialTiles;
  final bool aerial;
  final ValueChanged<bool>? onAerialChanged;

  @override
  State<HolePlacementScreen> createState() => _HolePlacementScreenState();
}

class _HolePlacementScreenState extends State<HolePlacementScreen> {
  late GeoPoint? _tee = widget.line.isEmpty ? null : widget.line.first;
  late GeoPoint? _green = widget.line.length < 2 ? null : widget.line.last;
  late bool _aerial = widget.aerial;

  // Zoom und Verschiebung, wie bei der Lochkarte.
  double _zoom = 1;
  Offset _shift = Offset.zero;
  double _startZoom = 1;
  Offset _startShift = Offset.zero;
  Offset _startFocal = Offset.zero;

  void _tap(Offset local, HoleProjection projection) {
    final point = projection.toGeo(local);
    setState(() {
      if (_tee == null) {
        _tee = point;
      } else if (_green == null) {
        _green = point;
      } else {
        // Beide gesetzt: Den näheren Punkt verschieben.
        final toTee = (projection.toScreen(_tee!) - local).distance;
        final toGreen = (projection.toScreen(_green!) - local).distance;
        if (toTee < toGreen) {
          _tee = point;
        } else {
          _green = point;
        }
      }
    });
  }

  void _scaleStart(ScaleStartDetails d) {
    _startZoom = _zoom;
    _startShift = _shift;
    _startFocal = d.localFocalPoint;
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    setState(() {
      // Bis 12-fach: Auf der ganzen Anlage braucht es mehr Zoom als auf
      // einem einzelnen Loch, um einen Abschlag genau zu treffen.
      _zoom = (_startZoom * d.scale).clamp(0.5, 12.0);
      final anchor = (_startFocal - _startShift) / _startZoom;
      _shift = d.localFocalPoint - anchor * _zoom;
    });
  }

  /// Kürzer ist kein Loch (auch kein Pitch-&-Putt), länger auch nicht
  /// (gleich wie beim Eintippen der Länge).
  static const _minMeters = 20, _maxMeters = 1000;

  /// Beide Punkte gesetzt und die Länge passt.
  bool get _valid {
    final tee = _tee, green = _green;
    if (tee == null || green == null) return false;
    final meters = tee.distanceTo(green);
    return meters >= _minMeters && meters <= _maxMeters;
  }

  String get _instruction {
    final tee = _tee, green = _green;
    if (tee == null) return 'Tippe auf den Abschlag.';
    if (green == null) return 'Jetzt auf das Grün tippen.';
    final meters = tee.distanceTo(green);
    if (meters < _minMeters) {
      return 'Abschlag und Grün liegen zu nahe beieinander.';
    }
    final length = formatDistance(meters, widget.unit);
    if (meters > _maxMeters) {
      return 'Länge $length: zu lang für ein Loch. Tippe, um einen Punkt '
          'zu verschieben.';
    }
    return 'Länge $length. Tippe, um einen Punkt zu verschieben.';
  }

  @override
  Widget build(BuildContext context) {
    final tiles = widget.aerialTiles;
    final aerial = _aerial && tiles != null;
    final tee = _tee, green = _green;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CircleBackButton(),
                  const SizedBox(width: 12),
                  Text(
                    'Loch ${widget.number} setzen',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Feste Höhe für zwei Zeilen: Sonst rutscht die Karte, sobald
              // der Hinweis länger wird, und der nächste Tipp trifft daneben.
              SizedBox(
                height: 44,
                child: Text(
                  _instruction,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Semantics(
                  label: 'Karte zum Setzen von Loch ${widget.number}',
                  image: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: ColoredBox(
                      color: mapGrass,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final projection = HoleProjection.northUp(
                            area: widget.area,
                            size: constraints.biggest,
                            minSpanMeters: 200,
                          ).zoomed(_zoom, _shift);
                          return GestureDetector(
                            onTapUp: (d) => _tap(d.localPosition, projection),
                            onScaleStart: _scaleStart,
                            onScaleUpdate: _scaleUpdate,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // Gezeichnete Karte unter dem Luftbild, für
                                // fehlende Kacheln (kein Empfang).
                                if (aerial)
                                  RepaintBoundary(
                                    child: CustomPaint(
                                      painter: FeaturesPainter(
                                        widget.course.features,
                                        projection,
                                      ),
                                    ),
                                  ),
                                if (aerial)
                                  RepaintBoundary(
                                    child: CustomPaint(
                                      painter: AerialPainter(
                                        tiles,
                                        projection,
                                        MediaQuery.devicePixelRatioOf(context),
                                      ),
                                    ),
                                  ),
                                CustomPaint(
                                  painter: _PlacementPainter(
                                    course: widget.course,
                                    projection: projection,
                                    drawFeatures: !aerial,
                                    others: widget.others,
                                    tee: tee,
                                    green: green,
                                  ),
                                ),
                                Positioned(
                                  left: 8,
                                  bottom: 8,
                                  child: MapAttribution(aerial: aerial),
                                ),
                                if (tiles != null)
                                  Positioned(
                                    right: 8,
                                    bottom: 8,
                                    child: MapLayerButton(
                                      aerial: aerial,
                                      onPressed: () {
                                        setState(() => _aerial = !aerial);
                                        widget.onAerialChanged?.call(!aerial);
                                      },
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: tee == null
                          ? null
                          : () => setState(() => _tee = _green = null),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                      ),
                      child: const Text('Neu beginnen'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _valid
                          ? () => Navigator.of(context).pop([tee!, green!])
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 50),
                      ),
                      child: const Text('Übernehmen'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gezeichnete Anlage (ohne Luftbild), die anderen Löcher blass und das
/// aktuelle Loch mit Abschlag, Linie und Fahne.
class _PlacementPainter extends CustomPainter {
  _PlacementPainter({
    required this.course,
    required this.projection,
    required this.drawFeatures,
    required this.others,
    required this.tee,
    required this.green,
  });

  final CourseDetails course;
  final HoleProjection projection;
  final bool drawFeatures;
  final List<CourseHole> others;
  final GeoPoint? tee;
  final GeoPoint? green;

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
    final faint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final hole in others) {
      if (hole.hasLine) {
        canvas.drawPath(pathThrough(hole.line, toScreen), faint);
      }
    }

    final tee = this.tee, green = this.green;
    if (tee != null && green != null) {
      canvas.drawLine(
        toScreen(tee),
        toScreen(green),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    if (tee != null) paintTee(canvas, toScreen(tee));
    if (green != null) paintFlag(canvas, toScreen(green));
  }

  @override
  bool shouldRepaint(_PlacementPainter old) =>
      old.projection != projection ||
      old.drawFeatures != drawFeatures ||
      old.tee != tee ||
      old.green != green ||
      old.others != others;
}
