import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';
import '../models/tee_spot.dart';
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
///
/// Mit [teeName] setzt man nur einen Abschlag: Das Grün (Ende von [line])
/// bleibt, zurück kommt [Abschlag]. [teeAt] ist seine bisherige Lage.
Future<List<GeoPoint>?> showHolePlacement(
  BuildContext context, {
  required int number,
  required CourseDetails course,
  required List<GeoPoint> area,
  List<GeoPoint> line = const [],
  List<CourseHole> others = const [],
  String? teeName,
  GeoPoint? teeAt,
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
      teeName: teeName,
      teeAt: teeAt,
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
    this.teeName,
    this.teeAt,
    this.unit = DistanceUnit.meters,
    this.aerialTiles,
    this.aerial = false,
    this.onAerialChanged,
  }) : assert(teeName == null || line.length >= 2, 'Abschlag braucht Grün');

  final int number;
  final CourseDetails course;

  /// Was die Karte am Anfang zeigt (z. B. Umrisse und Löcher der Anlage).
  final List<GeoPoint> area;

  /// Bisherige Spiellinie des Lochs, leer = noch keine.
  final List<GeoPoint> line;

  /// Die anderen Löcher des Platzes, zur Orientierung blass gezeichnet.
  final List<CourseHole> others;

  /// Nur diesen Abschlag setzen (z. B. „58“), das Grün steht fest.
  /// null = Abschlag und Grün des Lochs setzen.
  final String? teeName;

  /// Bisherige Lage des Abschlags [teeName], null = noch keine.
  final GeoPoint? teeAt;
  final DistanceUnit unit;
  final AerialTiles? aerialTiles;
  final bool aerial;
  final ValueChanged<bool>? onAerialChanged;

  @override
  State<HolePlacementScreen> createState() => _HolePlacementScreenState();
}

class _HolePlacementScreenState extends State<HolePlacementScreen> {
  late GeoPoint? _tee = _teeOnly
      ? widget.teeAt
      : (widget.line.isEmpty ? null : widget.line.first);
  late GeoPoint? _green = widget.line.length < 2 ? null : widget.line.last;

  /// Modus „nur einen Abschlag setzen“.
  bool get _teeOnly => widget.teeName != null;

  /// Weg vom Abschlag zum Grün: im Abschlag-Modus entlang der Spiellinie
  /// (mit Knick), sonst gerade.
  List<GeoPoint> get _path {
    final tee = _tee, green = _green;
    if (tee == null || green == null) return const [];
    return _teeOnly ? pathFrom(widget.line, tee) : [tee, green];
  }

  late bool _aerial = widget.aerial;

  // Zoom und Verschiebung, wie bei der Lochkarte.
  double _zoom = 1;
  Offset _shift = Offset.zero;
  double _startZoom = 1;
  Offset _startShift = Offset.zero;
  Offset _startFocal = Offset.zero;

  void _tap(Offset local, HoleProjection projection) {
    final point = projection.toGeo(local);
    if (_teeOnly) {
      // Auf einer Abschlagfläche aus OSM: deren Mitte.
      setState(() => _tee = snapToTeeArea(point, widget.course.features));
      return;
    }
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
    final path = _path;
    if (path.isEmpty) return false;
    final meters = pathLength(path);
    return meters >= _minMeters && meters <= _maxMeters;
  }

  String get _instruction {
    final tee = _tee, green = _green;
    if (tee == null) {
      return _teeOnly
          ? 'Tippe auf den Abschlag „${widget.teeName}“.'
          : 'Tippe auf den Abschlag.';
    }
    if (green == null) return 'Jetzt auf das Grün tippen.';
    final meters = pathLength(_path);
    if (meters < _minMeters) {
      return 'Abschlag und Grün liegen zu nahe beieinander.';
    }
    final length = formatDistance(meters, widget.unit);
    if (meters > _maxMeters) {
      return 'Länge $length: zu lang für ein Loch. Tippe, um einen Punkt '
          'zu verschieben.';
    }
    if (_teeOnly) {
      return 'Länge ab ${widget.teeName}: $length. Tippe, um ihn zu '
          'verschieben.';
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
                  Expanded(
                    child: Text(
                      _teeOnly
                          ? 'Loch ${widget.number} · ${widget.teeName}'
                          : 'Loch ${widget.number} setzen',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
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
                                    path: _path,
                                    highlightTees: _teeOnly,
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
                          : () => setState(() {
                              _tee = null;
                              // Im Abschlag-Modus bleibt das Grün.
                              if (!_teeOnly) _green = null;
                            }),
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
                          ? () =>
                                Navigator.of(context)
                                    .pop(_teeOnly ? [tee!] : [tee!, green!])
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
    required this.path,
    required this.highlightTees,
  });

  final CourseDetails course;
  final HoleProjection projection;
  final bool drawFeatures;
  final List<CourseHole> others;
  final GeoPoint? tee;
  final GeoPoint? green;

  /// Weg vom Abschlag zum Grün, leer = noch nicht beide gesetzt.
  final List<GeoPoint> path;

  /// Abschlagflächen aus OSM weiss umranden (zum Antippen).
  final bool highlightTees;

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

    if (highlightTees) {
      final outline = Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      for (final f in course.features) {
        if (f.kind != FeatureKind.tee || f.rings.isEmpty) continue;
        canvas.drawPath(pathThrough(f.rings.first, toScreen)..close(), outline);
      }
    }

    final tee = this.tee, green = this.green;
    if (path.length >= 2) {
      canvas.drawPath(
        pathThrough(path, toScreen),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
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
      old.path != path ||
      old.highlightTees != highlightTees ||
      old.others != others;
}
