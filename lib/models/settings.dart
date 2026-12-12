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

/// Einstellungen der App.
class Settings {
  const Settings({
    this.distanceUnit = DistanceUnit.meters,
    this.startWithMap = false,
    this.aerial = false,
  });

  final DistanceUnit distanceUnit;

  /// Runde in der Kartenansicht öffnen statt in der Scorecard. Merkt sich,
  /// was man zuletzt gewählt hat.
  final bool startWithMap;

  /// Auf der Karte das Luftbild (swisstopo) statt der gezeichneten Karte.
  final bool aerial;

  /// Kopie mit geänderten Werten. Settings ist unveränderlich (alle Felder
  /// `final`), deshalb entsteht bei jeder Änderung ein neues Objekt.
  Settings copyWith({
    DistanceUnit? distanceUnit,
    bool? startWithMap,
    bool? aerial,
  }) => Settings(
    distanceUnit: distanceUnit ?? this.distanceUnit,
    startWithMap: startWithMap ?? this.startWithMap,
    aerial: aerial ?? this.aerial,
  );
}
