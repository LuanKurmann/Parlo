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
/// dafür). [lengths]: eigene Längen je Lochnummer in Metern; fehlt ein
/// Loch, gilt die Länge des Lochs (aus OSM oder von Hand).
class CourseTee {
  const CourseTee({required this.name, this.color, this.lengths = const {}});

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
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    if (color != null) 'color': color!.name,
    if (lengths.isNotEmpty)
      'len': {for (final e in lengths.entries) '${e.key}': e.value},
  };

  /// Frei gewählt, z. B. „58“ oder „Gelb“.
  final String name;
  final TeeColor? color;
  final Map<int, int> lengths;

  /// Gleicher Abschlag? Gross/klein und Leerzeichen am Rand zählen nicht:
  /// „gelb “ und „Gelb“ sind derselbe.
  bool isNamed(String other) => normalize(name) == normalize(other);

  static String normalize(String name) => name.trim().toLowerCase();

  /// Kopie mit neuem Namen und neuer Farbe, Längen bleiben.
  CourseTee renamed(String name, TeeColor? color) =>
      CourseTee(name: name.trim(), color: color, lengths: lengths);

  /// Kopie mit eigener Länge [meters] für Loch [hole]; null entfernt sie.
  CourseTee withLength(int hole, int? meters) {
    final changed = {...lengths}..remove(hole);
    if (meters != null) changed[hole] = meters;
    return CourseTee(name: name, color: color, lengths: changed);
  }
}
