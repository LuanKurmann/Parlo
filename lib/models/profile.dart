/// Name und Handicap aus dem Onboarding.
class Profile {
  const Profile({this.name = '', this.handicap});

  /// Kann leer sein: Der Name ist freiwillig.
  final String name;

  /// Erstes Wort des Namens, für "Hoi Anna." (Doppelnamen mit
  /// Bindestrich bleiben ganz). Leer, wenn es keinen Namen gibt.
  String get firstName => name.trim().split(' ').first;

  /// null = noch kein Handicap. Sonst −10.0 bis 54.0, eine Nachkommastelle.
  /// Negativ = Plus-Handicap (besser als 0), angezeigt als "+2.4".
  final double? handicap;

  /// Plus-Handicap +10.0; die besten Spieler der Welt liegen um +8.
  static const minHandicap = -10.0;
  static const maxHandicap = 54.0;

  /// Handicap für die Anzeige: "Handicap 27.4" oder "Kein Handicap".
  String get handicapText => handicap == null
      ? 'Kein Handicap'
      : 'Handicap ${formatHandicap(handicap!)}';

  /// "27.4", "0.0" oder für ein Plus-Handicap "+2.4" (WHS-Schreibweise:
  /// Das Plus heisst, dass man Schläge *zugibt* statt erhält).
  static String formatHandicap(double value) =>
      value < 0 ? '+${(-value).toStringAsFixed(1)}' : value.toStringAsFixed(1);

  /// Handicap um [tenths] Zehntel ändern, begrenzt auf +10 bis 54.
  ///
  /// Gerechnet wird in ganzen Zehnteln: 0.1 ist im Computer keine exakte
  /// Zahl, und 27.3 + 0.1 ergäbe sonst z. B. 27.400000000000002.
  static double stepHandicap(double value, int tenths) {
    final next = (value * 10).round() + tenths;
    return (next / 10).clamp(minHandicap, maxHandicap);
  }
}
