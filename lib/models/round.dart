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
    this.tee,
  });

  /// Anzeigename, z. B. "Golfpark Moossee · 18 Loch".
  final String courseName;

  /// Welche Anlage aus OSM (wie in CourseRepository.keyFor), z. B.
  /// "way/164019638,way/335066640". null bei Runden auf dem Demo-Platz.
  final String? courseKey;

  /// Welcher Platz der Anlage, z. B. "18 Loch". null wie oben.
  final String? layoutName;

  /// Von welchem Abschlag gespielt wurde, z. B. „58“ oder „Gelb“.
  /// null = nicht gewählt (oder ältere Runde).
  final String? tee;

  final DateTime date;
  final List<HoleScore> holes;

  /// Zeile unter dem Namen: "[date] · 9 Loch". Die Lochzahl fehlt, wenn
  /// der Name sie schon nennt ("Golfpark Moossee · 18 Loch" bei 18 Löchern).
  String subtitle(String date) {
    final holesText = '${holes.length} Loch';
    // Mit " · " davor: Sonst passte "8 Loch" auch auf "… · 18 Loch".
    final named =
        courseName == holesText || courseName.endsWith(' · $holesText');
    final base = named ? date : '$date · $holesText';
    return tee == null ? base : '$base · Abschlag $tee';
  }

  // Getter berechnen Werte bei jedem Aufruf neu aus den Löchern.
  // So können Summen nie "veralten".
  int get totalStrokes => holes.fold(0, (sum, h) => sum + h.strokes);
  int get totalPar => holes.fold(0, (sum, h) => sum + h.par);
  int get toPar => totalStrokes - totalPar;

  /// Löcher mit echtem Ergebnis, ohne aufgehobene. Nur sie zählen für
  /// Putts, Fairways, XP und Abzeichen.
  Iterable<HoleScore> get scoredHoles => holes.where((h) => !h.pickedUp);

  int get totalPutts => scoredHoles.fold(0, (sum, h) => sum + h.putts);
  int get penaltyStrokes => holes.fold(0, (sum, h) => sum + h.penaltyStrokes);

  /// Löcher, auf denen es ein Fairway gibt (Par 4 und 5).
  int get fairwayHoles => scoredHoles.where((h) => h.hasFairway).length;
  int get fairwaysHit =>
      scoredHoles.where((h) => h.fairway == Fairway.hit).length;

  /// Ersetzt ein Loch und gibt eine neue Runde zurück.
  Round updateHole(int index, HoleScore hole) {
    return Round(
      courseName: courseName,
      courseKey: courseKey,
      layoutName: layoutName,
      tee: tee,
      date: date,
      holes: [...holes]..[index] = hole,
    );
  }
}
