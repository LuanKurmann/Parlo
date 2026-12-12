/// Name und Handicap aus dem Onboarding.
class Profile {
  const Profile({this.name = '', this.handicap});

  /// Kann leer sein: Der Name ist freiwillig.
  final String name;

  /// null = noch kein Handicap. Sonst 0.0 bis 54.0, eine Nachkommastelle.
  final double? handicap;

  static const minHandicap = 0.0;
  static const maxHandicap = 54.0;

  /// Handicap für die Anzeige: "27.4" oder "Kein Handicap".
  String get handicapText => handicap == null
      ? 'Kein Handicap'
      : 'Handicap ${handicap!.toStringAsFixed(1)}';

  /// Handicap um [tenths] Zehntel ändern, begrenzt auf 0 bis 54.
  ///
  /// Gerechnet wird in ganzen Zehnteln: 0.1 ist im Computer keine exakte
  /// Zahl, und 27.3 + 0.1 ergäbe sonst z. B. 27.400000000000002.
  static double stepHandicap(double value, int tenths) {
    final next = (value * 10).round() + tenths;
    return (next / 10).clamp(minHandicap, maxHandicap);
  }
}
