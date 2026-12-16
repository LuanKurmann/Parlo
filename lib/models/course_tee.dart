import 'geo_point.dart';

/// Farbe eines Abschlags, für den Punkt neben dem Namen. Viele Plätze
/// benennen Abschläge nach Farben, andere (z. B. Moossee) nach Zahlen wie
/// „58“; dann bleibt die Farbe leer.
enum TeeColor {
  white('Weiss'),
  yellow('Gelb'),
  blue('Blau'),
  red('Rot'),
  black('Schwarz'),
  orange('Orange'),
  green('Grün');

  const TeeColor(this.label);

  final String label;
}

/// Ein Abschlag eines Platzes, selbst angelegt (OSM kennt keine Namen
/// dafür). Pro Lochnummer kann er eine eigene Länge ([lengths], von Hand,
/// z. B. von der Scorecard) und eine Lage ([positions], beim Spielen
/// gelernt oder auf der Karte gesetzt) haben.
class CourseTee {
  const CourseTee({
    required this.name,
    this.color,
    this.lengths = const {},
    this.positions = const {},
  });

  factory CourseTee.fromJson(Map<String, dynamic> json) => CourseTee(
    name: json['name'] as String,
    color: switch (json['color']) {
      final String c => TeeColor.values.asNameMap()[c],
      _ => null,
    },
    // JSON kennt nur Text als Schlüssel: {"1": 321} wird zu {1: 321}.
    lengths: {
      for (final MapEntry(:key, :value)
          in ((json['len'] as Map?) ?? const {}).entries)
        int.parse(key as String): value as int,
    },
    positions: {
      for (final MapEntry(:key, :value)
          in ((json['pos'] as Map?) ?? const {}).entries)
        int.parse(key as String): GeoPoint(
          ((value as List)[0] as num).toDouble(),
          (value[1] as num).toDouble(),
        ),
    },
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    if (color != null) 'color': color!.name,
    if (lengths.isNotEmpty)
      'len': {for (final e in lengths.entries) '${e.key}': e.value},
    if (positions.isNotEmpty)
      'pos': {
        for (final e in positions.entries)
          '${e.key}': [
            double.parse(e.value.lat.toStringAsFixed(7)),
            double.parse(e.value.lon.toStringAsFixed(7)),
          ],
      },
  };

  /// Frei gewählt, z. B. „58“ oder „Gelb“.
  final String name;
  final TeeColor? color;
  final Map<int, int> lengths;

  /// Wo der Abschlag auf Loch n liegt.
  final Map<int, GeoPoint> positions;

  /// Gleicher Abschlag? Gross/klein und Leerzeichen am Rand zählen nicht:
  /// „gelb “ und „Gelb“ sind derselbe.
  bool isNamed(String other) => normalize(name) == normalize(other);

  static String normalize(String name) => name.trim().toLowerCase();

  /// Kopie mit neuem Namen und neuer Farbe, Längen bleiben.
  CourseTee renamed(String name, TeeColor? color) => CourseTee(
    name: name.trim(),
    color: color,
    lengths: lengths,
    positions: positions,
  );

  /// Kopie mit eigener Länge [meters] für Loch [hole]; null entfernt sie.
  CourseTee withLength(int hole, int? meters) {
    final changed = {...lengths}..remove(hole);
    if (meters != null) changed[hole] = meters;
    return CourseTee(
      name: name,
      color: color,
      lengths: changed,
      positions: positions,
    );
  }

  /// Kopie mit Lage [at] auf Loch [hole]; null entfernt sie.
  CourseTee withPosition(int hole, GeoPoint? at) {
    final changed = {...positions}..remove(hole);
    if (at != null) changed[hole] = at;
    return CourseTee(
      name: name,
      color: color,
      lengths: lengths,
      positions: changed,
    );
  }
}
