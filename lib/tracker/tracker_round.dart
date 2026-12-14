import '../models/geo_point.dart';
import '../models/hole_score.dart';
import '../models/round.dart';
import '../models/shot.dart';

/// Eine fertige Runde aus der Runden-Datei des Trackers (R0001.TXT, Format
/// siehe save_round_locked in hardware/tracker/main/course.c):
///
/// ```text
/// course C1A2B3C4.JSN
/// id way/1,way/2|9 Loch
/// name Golfpark Moossee 9 Loch
/// date 2026-12-14T09:30:00Z
/// hole 1 5 452            (Nummer, Par, Meter; Zeile i = Loch i)
/// shot 0 47.01 7.48       (Loch 0-basiert, Stelle des Schlags)
/// ball 0 1 47.02 7.49     (Ball auf dem Grün, 1 = mit Position)
/// putts 0 2
/// ```
///
/// Gibt null zurück, wenn kein Loch gespielt wurde. [now] gilt als Datum,
/// wenn das GPS beim Spielen noch keine Zeit kannte.
///
/// [clubFor] übersetzt die Schlüssel der Schläger (`club 0 1 iron7`) in
/// Schläger der App; ohne bleiben die Schläge ohne Schläger.
Round? roundFromTracker(
  String text, {
  required DateTime now,
  Club Function(String key)? clubFor,
}) {
  String? id, name;
  DateTime? date;
  final holes = <({int number, int par, int length})>[];
  final marks = <int, List<GeoPoint>>{};
  final balls = <int, GeoPoint?>{};
  final putts = <int, int>{};
  final clubs = <(int, int), String>{};

  for (final line in text.split('\n')) {
    final trimmed = line.trim();
    final space = trimmed.indexOf(' ');
    if (space < 0) continue;
    final key = trimmed.substring(0, space);
    final rest = trimmed.substring(space + 1);
    final f = rest.split(' ');
    switch (key) {
      case 'id':
        id = rest;
      case 'name':
        name = rest;
      case 'date':
        date = DateTime.tryParse(rest)?.toLocal();
      case 'hole' when f.length >= 2:
        holes.add((
          number: int.tryParse(f[0]) ?? holes.length + 1,
          par: int.tryParse(f[1]) ?? 0,
          length: f.length > 2 ? int.tryParse(f[2]) ?? 0 : 0,
        ));
      case 'shot' when f.length == 3:
        final point = _point(f[1], f[2]);
        final hole = int.tryParse(f[0]);
        if (point != null && hole != null) (marks[hole] ??= []).add(point);
      case 'ball' when f.length == 4:
        final hole = int.tryParse(f[0]);
        if (hole != null) balls[hole] = f[1] == '1' ? _point(f[2], f[3]) : null;
      case 'club' when f.length == 3:
        final hole = int.tryParse(f[0]), shot = int.tryParse(f[1]);
        if (hole != null && shot != null) clubs[(hole, shot)] = f[2];
      case 'putts' when f.length == 2:
        final hole = int.tryParse(f[0]);
        final count = int.tryParse(f[1]);
        if (hole != null && count != null) putts[hole] = count;
    }
  }

  final scores = <HoleScore>[];
  for (var i = 0; i < holes.length; i++) {
    final hole = holes[i];
    final points = marks[i] ?? const <GeoPoint>[];
    final holePutts = putts[i] ?? 0;
    final strokes = points.length + holePutts;
    if (strokes == 0) continue; // nicht gespielt
    final ball = balls[i];
    Club? club(int s) => switch (clubs[(i, s)]) {
      final key? => clubFor?.call(key),
      null => null,
    };
    scores.add(
      HoleScore(
        number: hole.number,
        // Ohne Par vom Tracker: wenigstens etwas Sinnvolles anzeigen
        par: hole.par > 0 ? hole.par : 4,
        lengthMeters: hole.length,
        strokes: strokes,
        putts: holePutts,
        shots: [
          // Ein Schlag geht von seiner Stelle bis zur nächsten, der letzte
          // bis zum markierten Ball auf dem Grün. Ohne Ende bleibt er weg:
          // Er zählt trotzdem (strokes), hat aber keine Distanz.
          for (var s = 0; s < points.length; s++)
            if (s + 1 < points.length)
              Shot(from: points[s], to: points[s + 1], club: club(s))
            else if (ball != null)
              Shot(from: points[s], to: ball, club: club(s), onGreen: true),
        ],
      ),
    );
  }
  if (scores.isEmpty) return null;

  // id = "<Anlage>|<Platz>" wie in tracker_screen.dart
  final bar = id?.lastIndexOf('|') ?? -1;
  return Round(
    courseName: name ?? 'Tracker-Runde',
    courseKey: bar > 0 ? id!.substring(0, bar) : null,
    layoutName: bar > 0 ? id!.substring(bar + 1) : null,
    date: date ?? now,
    holes: scores,
    fromTracker: true,
  );
}

GeoPoint? _point(String lat, String lon) {
  final a = double.tryParse(lat), b = double.tryParse(lon);
  return a == null || b == null ? null : GeoPoint(a, b);
}
