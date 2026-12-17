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
  other('Strafschlag', 1),

  /// Aus oder verloren, aber nicht von der alten Stelle weiter, sondern
  /// in der Nähe gedroppt (Platzregel E-5): zwei Strafschläge. Entsteht
  /// nur auf der Karte mit "Hier droppen", steht nicht zur Auswahl.
  outOfBoundsDrop('Aus oder verloren, Drop', 2);

  const PenaltyType(this.label, this.strokes);

  final String label;
  final int strokes;

  /// Muss der Ball danach woanders weiterspielen? Bei einem Regelverstoss
  /// nicht: Er bleibt, wo er ist.
  bool get movesBall => switch (this) {
    water || outOfBounds || lostBall || unplayable => true,
    ruleBreach || other || outOfBoundsDrop => false,
  };

  /// Aus oder verloren: Gedroppt (statt von der alten Stelle) kostet es
  /// zwei Strafschläge statt einem, siehe [outOfBoundsDrop].
  bool get dropCostsTwo => this == outOfBounds || this == lostBall;
}

/// Wo der Abschlag gelandet ist (nur bei Par 4 und Par 5).
enum Fairway {
  left('Links'),
  hit('Getroffen'),
  right('Rechts');

  const Fairway(this.label);

  final String label;
}
