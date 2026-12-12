import 'dart:math';
import 'dart:ui';

import '../models/geo_point.dart';

/// Rechnet GPS-Punkte eines Lochs in Bildschirm-Pixel um (und zurück).
///
/// Das Loch wird so gedreht, dass der Abschlag unten und das Grün oben
/// liegt, und so gross wie möglich in [size] eingepasst.
class HoleProjection {
  HoleProjection._(
    this._origin,
    this._k,
    this._angle,
    this._scale,
    this._center,
  );

  /// Passt die Spiellinie [line] (Abschlag … Grün) in [size] ein, mit
  /// [marginMeters] Rand rundherum und zusätzlich [topPadding] Pixeln oben
  /// (Platz für die Fahne, die über das Grün hinausragt).
  ///
  /// [minSpanMeters]: So viele Meter zeigt die Karte mindestens in jede
  /// Richtung. Sonst würde ein kurzer Rest (z. B. ein Chip über 20 m)
  /// riesig vergrössert.
  factory HoleProjection.fit({
    required List<GeoPoint> line,
    required Size size,
    double marginMeters = 30,
    double topPadding = 0,
    double minSpanMeters = 0,
  }) {
    final origin = line.first;
    final toGreen = _local(line.last, origin);
    return _fit(
      line,
      origin: origin,
      // Richtung Abschlag -> Grün, im Uhrzeigersinn ab Norden.
      angle: atan2(toGreen.dx, toGreen.dy),
      size: size,
      marginMeters: marginMeters,
      topPadding: topPadding,
      minSpanMeters: minSpanMeters,
    );
  }

  /// Ganze Fläche [area] (z. B. eine Anlage), Norden oben, wie eine
  /// normale Landkarte. Für den Platz-Editor.
  factory HoleProjection.northUp({
    required List<GeoPoint> area,
    required Size size,
    double marginMeters = 30,
    double minSpanMeters = 0,
  }) => _fit(
    area,
    origin: area.first,
    angle: 0,
    size: size,
    marginMeters: marginMeters,
    topPadding: 0,
    minSpanMeters: minSpanMeters,
  );

  /// Meter östlich (x) und nördlich (y) von [origin].
  static Offset _local(GeoPoint p, GeoPoint origin) => Offset(
    (p.lon - origin.lon) * cos(origin.lat * pi / 180) * _metersPerDegree,
    (p.lat - origin.lat) * _metersPerDegree,
  );

  /// Dreht um [angle] und passt alle [points] in [size] ein.
  static HoleProjection _fit(
    List<GeoPoint> points, {
    required GeoPoint origin,
    required double angle,
    required Size size,
    required double marginMeters,
    required double topPadding,
    required double minSpanMeters,
  }) {
    final k = cos(origin.lat * pi / 180);
    var minX = 0.0, maxX = 0.0, minY = 0.0, maxY = 0.0;
    for (final p in points) {
      final r = _rotate(_local(p, origin), angle);
      minX = min(minX, r.dx);
      maxX = max(maxX, r.dx);
      minY = min(minY, r.dy);
      maxY = max(maxY, r.dy);
    }
    minX -= marginMeters;
    maxX += marginMeters;
    minY -= marginMeters;
    maxY += marginMeters;
    // Zu klein? Gleichmässig um die Mitte vergrössern.
    void widen(double lo, double hi, void Function(double, double) set) {
      final missing = minSpanMeters - (hi - lo);
      if (missing > 0) set(lo - missing / 2, hi + missing / 2);
    }

    widen(minX, maxX, (lo, hi) => (minX, maxX) = (lo, hi));
    widen(minY, maxY, (lo, hi) => (minY, maxY) = (lo, hi));
    final height = size.height - topPadding;
    final scale = min(size.width / (maxX - minX), height / (maxY - minY));
    // Wo der Ursprung (lokal 0/0) auf dem Bildschirm landet: Mitte der
    // Punkte in die Mitte der Fläche. y zeigt am Bildschirm nach unten.
    final center = Offset(
      size.width / 2 - scale * (minX + maxX) / 2,
      topPadding + height / 2 + scale * (minY + maxY) / 2,
    );
    return HoleProjection._(origin, k, angle, scale, center);
  }

  /// 1 Grad Breite in Metern (über kurze Strecken genau genug).
  static const _metersPerDegree = 111320.0;

  final GeoPoint _origin;
  final double _k;
  final double _angle;
  final double _scale;
  final Offset _center;

  /// Wie viele Pixel ein Meter ist.
  double get pixelsPerMeter => _scale;

  /// Dieselbe Projektion, auf dem Bildschirm um [factor] vergrössert und
  /// danach um [shift] verschoben (Fingerzoom). Aus `p * factor + shift`
  /// wird einfach ein neuer Mittelpunkt und ein neuer Massstab.
  HoleProjection zoomed(double factor, Offset shift) => HoleProjection._(
    _origin,
    _k,
    _angle,
    _scale * factor,
    _center * factor + shift,
  );

  /// Gleich, wenn alle Werte gleich sind. So zeichnen die Painter nur neu,
  /// wenn sich die Karte wirklich bewegt hat.
  @override
  bool operator ==(Object other) =>
      other is HoleProjection &&
      other._origin == _origin &&
      other._angle == _angle &&
      other._scale == _scale &&
      other._center == _center;

  @override
  int get hashCode => Object.hash(_origin, _angle, _scale, _center);

  Offset toScreen(GeoPoint p) {
    final r = _rotate(
      Offset(
        (p.lon - _origin.lon) * _k * _metersPerDegree,
        (p.lat - _origin.lat) * _metersPerDegree,
      ),
      _angle,
    );
    return Offset(_center.dx + r.dx * _scale, _center.dy - r.dy * _scale);
  }

  /// Umkehrung von [toScreen]: Welcher GPS-Punkt liegt unter dem Finger?
  GeoPoint toGeo(Offset screen) {
    final r = Offset(
      (screen.dx - _center.dx) / _scale,
      (_center.dy - screen.dy) / _scale,
    );
    final m = _rotate(r, -_angle);
    return GeoPoint(
      _origin.lat + m.dy / _metersPerDegree,
      _origin.lon + m.dx / (_k * _metersPerDegree),
    );
  }

  /// Dreht [p] um [angle] gegen den Uhrzeigersinn. Ein Punkt in Richtung
  /// [angle] (ab Norden im Uhrzeigersinn) zeigt danach genau nach oben.
  static Offset _rotate(Offset p, double angle) => Offset(
    p.dx * cos(angle) - p.dy * sin(angle),
    p.dx * sin(angle) + p.dy * cos(angle),
  );
}
