/// In welcher Einheit Distanzen angezeigt werden.
///
/// Gespeichert wird intern immer in Metern. Die Einheit betrifft nur die
/// Anzeige, deshalb kann man jederzeit umschalten, ohne Daten umzurechnen.
enum DistanceUnit {
  meters('m'),
  yards('yd');

  const DistanceUnit(this.label);

  /// Kurzzeichen für die Anzeige.
  final String label;
}

/// Einstellungen der App. Bisher nur die Einheit, später kommen z. B.
/// Standardansicht (Scorecard oder Karte) und Lochzahl dazu.
class Settings {
  const Settings({this.distanceUnit = DistanceUnit.meters});

  final DistanceUnit distanceUnit;

  /// Kopie mit geänderten Werten. Settings ist unveränderlich (alle Felder
  /// `final`), deshalb entsteht bei jeder Änderung ein neues Objekt.
  Settings copyWith({DistanceUnit? distanceUnit}) =>
      Settings(distanceUnit: distanceUnit ?? this.distanceUnit);
}
