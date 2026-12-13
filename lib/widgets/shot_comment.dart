import '../models/hole_score.dart';
import '../models/penalty.dart';
import '../models/settings.dart';
import '../utils/format.dart';
import 'pfiff.dart';

/// Was Pfiff sagt, nachdem ein Schlag auf der Karte erfasst wurde.
///
/// [hole] ist der Stand *nach* dem Schlag; der letzte Schlag ist der neue.
/// [fairway]: beim Abschlag aus der Karte erkannt (siehe `fairwayFor`).
/// Nur dann sagt Pfiff etwas zum Fairway; der Startwert "Getroffen" allein
/// heisst nichts.
(PfiffMood, String) shotComment(
  HoleScore hole, {
  DistanceUnit unit = DistanceUnit.meters,
  Fairway? fairway,
}) {
  final shot = hole.shots.last;
  // Strafschläge zählen mit: Aus vom Abschlag, dann aufs Grün = "in 3".
  final count = hole.shots.length + hole.penaltyStrokes;

  if (shot.onGreen) {
    // Grün "in Regulation": spätestens mit Par minus 2 Schlägen.
    final mood = count <= hole.par - 2 ? PfiffMood.cheer : PfiffMood.happy;
    return (
      mood,
      'Auf dem Grün in $count! '
          'Mit ${hole.putts} ${hole.putts == 1 ? 'Putt' : 'Putts'}: '
          '${hole.scoreName}.',
    );
  }

  final club = shot.club;
  final distance =
      formatDistance(shot.meters, unit) +
      (club != null && club.exists ? ' mit dem ${club.label}' : '');

  // Abschlag auf Par 4 und 5: Pfiff kommentiert das Fairway.
  if (hole.shots.length == 1 && hole.hasFairway && fairway != null) {
    return switch (fairway) {
      Fairway.hit => (PfiffMood.cheer, 'Mitten aufs Fairway, $distance!'),
      Fairway.left => (PfiffMood.happy, '$distance, leicht links. Passt.'),
      Fairway.right => (PfiffMood.happy, '$distance, leicht rechts. Passt.'),
    };
  }
  if (shot.meters >= 200) return (PfiffMood.cheer, 'Wow, $distance!');
  if (shot.meters < 30) {
    return (PfiffMood.happy, 'Kurz, aber vorwärts. Weiter gehts!');
  }
  return (PfiffMood.happy, '$distance. Weiter gehts!');
}
