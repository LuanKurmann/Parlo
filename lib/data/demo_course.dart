import '../models/hole_score.dart';
import '../models/round.dart';

/// Beispieldaten aus dem Prototyp, bis echte Plätze aus OpenStreetMap kommen.
abstract final class DemoCourse {
  static const name = 'Golfclub Sonnenberg';

  static const _pars = [4, 3, 5, 4, 4, 3, 4, 5, 4, 4, 5, 3, 4, 4, 3, 5, 4, 4];
  static const _lengths = [
    342, 148, 465, 310, 378, 132, 355, 480, 366, //
    335, 472, 155, 348, 390, 141, 455, 322, 371,
  ];

  /// Neue Runde mit [holeCount] Löchern (9 oder 18).
  static Round newRound({int holeCount = 9, DateTime? date}) {
    return Round(
      courseName: name,
      date: date ?? DateTime.now(),
      holes: [
        for (var i = 0; i < holeCount; i++)
          HoleScore.start(
            number: i + 1,
            par: _pars[i],
            lengthMeters: _lengths[i],
          ),
      ],
    );
  }
}
