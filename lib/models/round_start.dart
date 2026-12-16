import 'course.dart';
import 'course_tee.dart';
import 'hole_score.dart';
import 'round.dart';

/// Welche Löcher eines 18-Loch-Platzes gespielt werden.
enum HoleSelection {
  all('18 Löcher'),
  front('Löcher 1–9'),
  back('Löcher 10–18');

  // Ein "enhanced enum": Jeder Wert trägt seine Beschriftung mit.
  const HoleSelection(this.label);

  final String label;

  /// Kurze Beschriftung für den Umschalter.
  String get shortLabel => switch (this) {
    all => '18',
    front => '1–9',
    back => '10–18',
  };
}

/// Neue Runde auf [layout] einer Anlage.
///
/// [courseName] ist der Name der Anlage; hat sie mehrere Plätze, wird der
/// Platz angehängt ("Golfpark Moossee · 9 Loch").
/// Löcher ohne bekannte Länge bekommen 0 (die Scorecard zeigt dann keine).
/// Mit Abschlag [tee] gelten dessen Längen, wo er eigene hat.
Round startRound({
  required String courseName,
  required String courseKey,
  required CourseDetails course,
  required CourseLayout layout,
  HoleSelection selection = HoleSelection.all,
  CourseTee? tee,
  required DateTime date,
}) {
  assert(layout.isComplete, 'Nur vollständige Plätze sind spielbar');
  // Die Wahl 1–9 / 10–18 gibt es nur auf 18 Löchern. Sonst (9 Löcher,
  // eigener 6-Loch-Platz …) wird immer der ganze Platz gespielt.
  final eighteen = layout.expectedHoles == 18;
  final first = eighteen && selection == HoleSelection.back ? 10 : 1;
  final count = !eighteen
      ? layout.expectedHoles
      : selection == HoleSelection.all
      ? 18
      : 9;
  return Round(
    courseName: course.layouts.length > 1
        ? '$courseName · ${layout.name}'
        : courseName,
    courseKey: courseKey,
    layoutName: layout.name,
    tee: tee?.name,
    date: date,
    holes: [
      for (var n = first; n < first + count; n++)
        HoleScore.start(
          number: n,
          par: layout.hole(n)!.par!,
          lengthMeters: layout.lengthFor(n, tee) ?? 0,
        ),
    ],
  );
}
