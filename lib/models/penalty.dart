/// Arten von Strafschlägen, wie im Prototyp.
///
/// Ein `enum` ist eine feste Liste von Werten. In Dart können Enums
/// zusätzlich eigene Felder haben, hier Anzeigename und Anzahl Schläge.
enum PenaltyType {
  water('Wasser', 1),
  outOfBounds('Aus', 1),
  lostBall('Ball verloren', 1),
  unplayable('Unspielbar', 1),
  ruleBreach('Regelverstoss', 2),

  /// Strafschlag ohne genaue Art (der "+"-Button in der Scorecard).
  other('Strafschlag', 1);

  const PenaltyType(this.label, this.strokes);

  final String label;
  final int strokes;
}

/// Wo der Abschlag gelandet ist (nur bei Par 4 und Par 5).
enum Fairway {
  left('Links'),
  hit('Getroffen'),
  right('Rechts');

  const Fairway(this.label);

  final String label;
}
