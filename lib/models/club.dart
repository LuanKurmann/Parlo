/// Ein Schläger: einer der Standard-Schläger oder ein eigener.
///
/// Früher ein `enum`. Ein Enum kennt aber nur Werte, die beim
/// Programmieren feststehen; eigene Schläger entstehen erst in der App.
/// Deshalb eine Klasse mit festen Konstanten (wie ein Enum) plus
/// [Club.custom] für eigene.
///
/// Gespeichert wird nur der [key]. Bei Standard-Schlägern ist das der
/// alte Enum-Name ("iron7"), so passen schon gespeicherte Schläge.
class Club {
  const Club._(this.key, this.label, this.short, this.defaultMeters)
    : exists = true;

  /// Eigener Schläger aus der Datenbank.
  Club.custom({required int id, required String name, required int meters})
    : key = '$_customPrefix$id',
      label = name,
      short = name.length <= 3 ? name : name.substring(0, 3),
      defaultMeters = meters,
      exists = true;

  /// Schläger, den es nicht mehr gibt (eigener Schläger gelöscht, aber in
  /// alten Schlägen noch erwähnt).
  const Club.unknown(this.key)
    : label = 'Gelöschter Schläger',
      short = '?',
      defaultMeters = 0,
      exists = false;

  static const _customPrefix = 'custom:';

  final String key;
  final String label;

  /// Kurzform für enge Stellen.
  final String short;

  /// Typische Distanz in Metern, bis eigene Messungen vorliegen. Bei
  /// eigenen Schlägern selbst eingetragen.
  final int defaultMeters;

  /// false bei [Club.unknown] (gelöschter eigener Schläger).
  final bool exists;

  bool get isCustom => key.startsWith(_customPrefix);

  /// Datenbank-ID eines eigenen Schlägers, sonst null.
  int? get customId =>
      isCustom ? int.tryParse(key.substring(_customPrefix.length)) : null;

  // Typische Distanzen für Amateure (Carry + Roll), als Startwerte.
  static const driver = Club._('driver', 'Driver', 'Dr', 210);
  static const wood3 = Club._('wood3', 'Holz 3', 'H3', 190);
  static const hybrid = Club._('hybrid', 'Hybrid', 'Hy', 175);
  static const iron4 = Club._('iron4', 'Eisen 4', 'E4', 165);
  static const iron5 = Club._('iron5', 'Eisen 5', 'E5', 155);
  static const iron6 = Club._('iron6', 'Eisen 6', 'E6', 145);
  static const iron7 = Club._('iron7', 'Eisen 7', 'E7', 135);
  static const iron8 = Club._('iron8', 'Eisen 8', 'E8', 125);
  static const iron9 = Club._('iron9', 'Eisen 9', 'E9', 115);
  static const pitchingWedge = Club._(
    'pitchingWedge',
    'Pitching Wedge',
    'PW',
    100,
  );
  static const gapWedge = Club._('gapWedge', 'Gap Wedge', 'GW', 85);
  static const sandWedge = Club._('sandWedge', 'Sand Wedge', 'SW', 70);
  static const lobWedge = Club._('lobWedge', 'Lob Wedge', 'LW', 55);

  /// Alle Standard-Schläger, vom längsten zum kürzesten.
  static const standard = [
    driver,
    wood3,
    hybrid,
    iron4,
    iron5,
    iron6,
    iron7,
    iron8,
    iron9,
    pitchingWedge,
    gapWedge,
    sandWedge,
    lobWedge,
  ];

  /// Höchstens so viele Schläger dürfen laut Golfregeln ins Bag.
  static const maxInBag = 14;

  /// Standard-Schläger zu einem gespeicherten Schlüssel, sonst null.
  static Club? standardByKey(String key) {
    for (final c in standard) {
      if (c.key == key) return c;
    }
    return null;
  }

  // Zwei Club-Objekte sind gleich, wenn der Schlüssel gleich ist (ein
  // eigener Schläger wird nach dem Laden neu erzeugt).
  @override
  bool operator ==(Object other) => other is Club && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => 'Club($key)';
}
