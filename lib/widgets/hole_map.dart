import 'dart:math';

import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/geo_point.dart';
import '../models/settings.dart';
import '../models/shot.dart';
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

/// Karte eines Lochs: Abschlag unten, Grün oben, mit allen Elementen aus
/// OpenStreetMap, den erfassten Schlägen und (falls bekannt) der eigenen
/// Position.
///
/// Antippen setzt ein Ziel; darunter steht die Distanz zum Ziel und vom
/// Ziel bis zum Grün. Nochmals aufs Ziel tippen entfernt es.
///
/// Das Ziel gehört dem Aufrufer ([target], [onTargetChanged]): Er braucht
/// es für "Ball liegt hier". Man nennt so ein Widget "kontrolliert" (wie
/// ein Textfeld mit Controller).
class HoleMap extends StatelessWidget {
  const HoleMap({
    super.key,
    required this.course,
    required this.hole,
    required this.onTargetChanged,
    this.target,
    this.shots = const [],
    this.position,
    this.unit = DistanceUnit.meters,
  });

  final CourseDetails course;

  /// Muss eine Spiellinie haben ([CourseHole.hasLine]).
  final CourseHole hole;
  final GeoPoint? target;
  final ValueChanged<GeoPoint?> onTargetChanged;
  final List<Shot> shots;
  final GeoPoint? position;
  final DistanceUnit unit;

  /// Eigene Position, falls auf diesem Loch.
  GeoPoint? get _player {
    final p = position;
    return p != null && isOnHole(p, hole) ? p : null;
  }

  void _tap(Offset local, HoleProjection projection) {
    final target = this.target;
    // Nahe beim bisherigen Ziel getippt: Ziel weg.
    if (target != null && (projection.toScreen(target) - local).distance < 24) {
      onTargetChanged(null);
    } else {
      onTargetChanged(projection.toGeo(local));
    }
  }

  String get _note {
    final target = this.target;
    if (target == null) {
      return switch (shots.length) {
        0 => 'Tippe, wo dein Ball liegt, oder orte ihn per GPS.',
        1 => '1 Schlag erfasst. Tippe, wo der Ball jetzt liegt.',
        final n => '$n Schläge erfasst. Tippe, wo der Ball jetzt liegt.',
      };
    }
    final player = _player;
    final from = player ?? ballPosition(hole, shots);
    String fmt(double m) => formatDistance(m.round(), unit);
    final text =
        '${fmt(from.distanceTo(target))} zum Ziel, danach '
        '${fmt(target.distanceTo(hole.green))} bis Grün.';
    return player == null && shots.isEmpty ? 'Vom Abschlag: $text' : text;
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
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
                      line: hole.line,
                      size: constraints.biggest,
                      topPadding: 28, // Fahne
                    );
                    return GestureDetector(
                      // onTapUp liefert die Stelle; localPosition ist
                      // relativ zur Karte, nicht zum Bildschirm.
                      onTapUp: (d) => _tap(d.localPosition, projection),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Ebene 1: Platz. Ändert sich nur beim Lochwechsel.
                          RepaintBoundary(
                            child: CustomPaint(
                              painter: _HolePainter(course, hole, projection),
                            ),
                          ),
                          // Ebene 2: Schläge, Ziel, Position.
                          CustomPaint(
                            painter: _OverlayPainter(
                              projection: projection,
                              shots: shots,
                              player: player,
                              start: player ?? ballPosition(hole, shots),
                              target: target,
                              green: hole.green,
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
  _HolePainter(this.course, this.hole, this.projection);

  final CourseDetails course;
  final CourseHole hole;
  final HoleProjection projection;

  @override
  void paint(Canvas canvas, Size size) {
    final toScreen = projection.toScreen;
    paintFeatures(canvas, course.features, toScreen, projection.pixelsPerMeter);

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

    // Abschlag: kleines Rechteck.
    final tee = toScreen(hole.tee);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: tee, width: 22, height: 11),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF15803D),
    );

    // Fahne auf dem Grün.
    final pin = toScreen(hole.green);
    final white = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(pin, pin.translate(0, -24), white);
    canvas.drawPath(
      Path()
        ..moveTo(pin.dx, pin.dy - 24)
        ..lineTo(pin.dx + 14, pin.dy - 19)
        ..lineTo(pin.dx, pin.dy - 14)
        ..close(),
      Paint()..color = const Color(0xFFC6F26B),
    );
    canvas.drawCircle(pin, 3, white);
  }

  @override
  bool shouldRepaint(_HolePainter old) =>
      old.course != course ||
      old.hole != hole ||
      old.projection.pixelsPerMeter != projection.pixelsPerMeter;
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
        canvas.drawLine(
          projection.toScreen(shot.from),
          projection.toScreen(shot.to),
          trail,
        );
      }
      for (final shot in shots) {
        final p = projection.toScreen(shot.to);
        canvas.drawCircle(p, 5, Paint()..color = const Color(0xFF0B5D2E));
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

  /// Gestrichelte weisse Linie von [a] nach [b].
  void _dashed(Canvas canvas, Offset a, Offset b, double opacity) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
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
