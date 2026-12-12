import 'hole_score.dart';
import 'penalty.dart';

/// Eine gespielte Runde: Platz, Datum und das Ergebnis jedes Lochs.
class Round {
  const Round({
    required this.courseName,
    required this.date,
    required this.holes,
    this.courseKey,
    this.layoutName,
  });

  /// Anzeigename, z. B. "Golfpark Moossee · 18 Loch".
  final String courseName;

  /// Welche Anlage aus OSM (wie in CourseRepository.keyFor), z. B.
  /// "way/164019638,way/335066640". null bei Runden auf dem Demo-Platz.
  final String? courseKey;

  /// Welcher Platz der Anlage, z. B. "18 Loch". null wie oben.
  final String? layoutName;

  final DateTime date;
  final List<HoleScore> holes;

  // Getter berechnen Werte bei jedem Aufruf neu aus den Löchern.
  // So können Summen nie "veralten".
  int get totalStrokes => holes.fold(0, (sum, h) => sum + h.strokes);
  int get totalPar => holes.fold(0, (sum, h) => sum + h.par);
  int get toPar => totalStrokes - totalPar;
  int get totalPutts => holes.fold(0, (sum, h) => sum + h.putts);
  int get penaltyStrokes => holes.fold(0, (sum, h) => sum + h.penaltyStrokes);

  /// Löcher, auf denen es ein Fairway gibt (Par 4 und 5).
  int get fairwayHoles => holes.where((h) => h.hasFairway).length;
  int get fairwaysHit => holes.where((h) => h.fairway == Fairway.hit).length;

  /// Ersetzt ein Loch und gibt eine neue Runde zurück.
  Round updateHole(int index, HoleScore hole) {
    return Round(
      courseName: courseName,
      courseKey: courseKey,
      layoutName: layoutName,
      date: date,
      holes: [...holes]..[index] = hole,
    );
  }
}
