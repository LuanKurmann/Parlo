// Gemeinsame Vorbereitung für die Store-Aufnahmen (Bilder und Video).
//
// Kein Test (der Name endet nicht auf _test.dart): Flutter führt die Datei
// nicht selbst aus, store_screenshots_test.dart und store_video_test.dart
// importieren sie.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/bundled_courses.dart';
import 'package:parlo/data/club_repository.dart';
import 'package:parlo/data/course_repository.dart';
import 'package:parlo/data/database.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/data/profile_repository.dart';
import 'package:parlo/data/round_repository.dart';
import 'package:parlo/data/settings_repository.dart';
import 'package:parlo/main.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/models/hole_score.dart';
import 'package:parlo/models/penalty.dart';
import 'package:parlo/models/profile.dart';
import 'package:parlo/models/round.dart';
import 'package:parlo/models/round_start.dart';
import 'package:parlo/models/settings.dart';
import 'package:parlo/models/shot.dart';
import 'package:parlo/services/location_service.dart';

import '../test/fakes/fake_location_service.dart';

const _osmIds = ['way/164019638', 'way/335066640'];
const _courseName = 'Golfpark Moossee';
const _layoutName = '18 Loch';

/// Die Beispielwelt für die Aufnahmen: Andrin (Handicap 16.4), zehn Runden
/// am Moossee mit sichtbarem Fortschritt und eine pausierte Runde auf
/// Loch 6. Auf Loch 7 liegt schon ein Drive.
///
/// Achtung: [create] löscht zuerst alle Daten der App.
class StoreDemo {
  StoreDemo._(this.db, this.course, this.layout, this.settings);

  final AppDatabase db;
  final CourseDetails course;
  final CourseLayout layout;

  /// Einstellungen für die Aufnahmen. Für Bilder ohne Animationen (Pfiff
  /// steht still, nichts blinzelt), fürs Video mit.
  final Settings settings;

  late final rounds = RoundRepository(db);
  late final _settingsRepo = SettingsRepository(db);
  late final _courses = CourseRepository(db, bundled: BundledCourses().load);

  /// GPS-Ersatz: iOS fragt so nie nach der Standort-Erlaubnis.
  final gps = StoreGps();

  /// Wo der Drive auf Loch 7 liegt.
  GeoPoint get drive => _alongLine(layout.hole(7)!.line, 218);

  static Future<StoreDemo> create({required bool animations}) async {
    final db = AppDatabase();
    await db.deleteEverything();
    final courses = CourseRepository(db, bundled: BundledCourses().load);
    final course = await _moossee(courses);
    await courses.save(_osmIds, course);
    final layout = course.layouts.firstWhere((l) => l.name == _layoutName);
    final demo = StoreDemo._(
      db,
      course,
      layout,
      Settings(animations: animations),
    );

    await ProfileRepository(db)
        .save(const Profile(name: 'Andrin', handicap: 16.4));
    await demo._settingsRepo.save(demo.settings);
    final now = DateTime.now();
    for (final r in _history(course, layout, now)) {
      await demo.rounds.saveFinishedRound(r);
    }

    // Pausierte Runde: Löcher 1–5 gespielt, auf Loch 7 schon ein Drive.
    var today = _newRound(course, layout, now);
    today = _fill(today, const [0, 1, 0, 0, -1]);
    today = today.updateHole(
      6,
      today.holes[6].addShot(
        Shot(from: layout.hole(7)!.tee, to: demo.drive, club: Club.driver),
      ),
    );
    await demo.rounds.savePausedRound(today, 5);
    return demo;
  }

  /// Neue pausierte Runde auf Loch 18 (Löcher 1–17 gespielt, +9 nach dem
  /// letzten Par): Beenden zeigt die Zusammenfassung mit Bestleistung.
  /// Setzt auch die Einstellungen zurück (Kartenansicht merkt sich die App).
  Future<void> prepareFinish() async {
    var finish = _newRound(course, layout, DateTime.now());
    finish = _fill(finish, const [
      1, 1, -1, 0, 1, 0, 1, 1, 0, //
      1, 0, 1, 1, -1, 1, 1, 1,
    ]);
    await rounds.savePausedRound(finish, 17);
    await _settingsRepo.save(settings);
  }

  /// Die App frisch starten (lädt alles neu aus der Datenbank).
  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ParloApp(
        repository: rounds,
        profileRepository: ProfileRepository(db),
        settingsRepository: _settingsRepo,
        courseRepository: _courses,
        clubRepository: ClubRepository(db),
        locationService: gps,
      ),
    );
  }
}

/// GPS-Ersatz: Standort erlaubt, Position setzt der Test. Wer zuhört,
/// bekommt sofort die aktuelle Position (wie echtes GPS nach dem Start).
class StoreGps extends FakeLocationService {
  StoreGps() : super(access: LocationAccess.granted);

  void moveTo(GeoPoint p) {
    position = p;
    controller.add(p);
  }

  @override
  Stream<GeoPoint> positions() async* {
    if (position != null) yield position!;
    yield* controller.stream;
  }
}

/// Wartet, bis [finder] etwas findet (höchstens 30 s). Fest eingebaute
/// Pausen wären beim ersten Start oft zu kurz. Gibt den ersten (bzw.
/// letzten) Treffer zurück.
Future<Finder> waitFor(
  WidgetTester tester,
  Finder finder, {
  bool last = false,
}) async {
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      throw StateError('Nicht gefunden: $finder');
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
  return last ? finder.last : finder.first;
}

/// Moossee aus den Testdaten (test/fixtures), sonst aus dem Netz.
///
/// Der Simulator läuft auf dem Mac und darf dessen Dateien lesen; das
/// Skript übergibt den Pfad. So hängen die Aufnahmen nicht davon ab, ob
/// Overpass gerade antwortet, und zeigen immer denselben Stand.
Future<CourseDetails> _moossee(CourseRepository courses) async {
  const fixture = String.fromEnvironment('MOOSSEE_FIXTURE');
  if (fixture.isNotEmpty && File(fixture).existsSync()) {
    final json = jsonDecode(File(fixture).readAsStringSync());
    return parseCourse(
      json as Map<String, dynamic>,
      name: _courseName,
      osmIds: _osmIds,
    );
  }
  return courses.details(name: _courseName, osmIds: _osmIds);
}

Round _newRound(CourseDetails course, CourseLayout layout, DateTime date) =>
    startRound(
      courseName: _courseName,
      courseKey: CourseRepository.keyFor(_osmIds),
      course: course,
      layout: layout,
      date: date,
    );

/// Trägt Ergebnisse ein: [toPar] je Loch ab Loch 1 (0 = Par, 1 = Bogey …).
///
/// Mit [layout] und [random] kommen auch Kartenschläge dazu (Abschlag und
/// zweiter Schlag) und ab und zu ein Ball im Wasser. So zeigt die
/// Statistik gemessene Schlägerdistanzen statt der Standardwerte.
Round _fill(
  Round round,
  List<int> toPar, {
  CourseLayout? layout,
  Random? random,
}) {
  var r = round;
  for (var i = 0; i < toPar.length; i++) {
    final h = r.holes[i];
    final strokes = h.par + toPar[i];
    final water = random != null && toPar[i] >= 2 && random.nextDouble() < 0.15;
    final line = layout?.hole(h.number)?.line;
    r = r.updateHole(
      i,
      HoleScore(
        number: h.number,
        par: h.par,
        lengthMeters: h.lengthMeters,
        strokes: strokes,
        putts: toPar[i] < 0 ? 1 : (toPar[i] > 1 && !water ? 3 : 2),
        fairway: h.hasFairway
            ? (toPar[i] > 0 && i.isEven ? Fairway.right : Fairway.hit)
            : null,
        penalties: water ? const [PenaltyType.water] : const [],
        shots: line == null || random == null
            ? const []
            : _shots(line, h.par, random),
      ),
    );
  }
  return r;
}

/// Abschlag und (auf Par 4/5) zweiter Schlag Richtung Grün.
List<Shot> _shots(List<GeoPoint> line, int par, Random random) {
  final tee = line.first, green = line.last;
  final length = tee.distanceTo(green);
  final Club first = par == 3 ? _clubFor(length) : Club.driver;
  final drive = par == 3
      ? length - 4 - random.nextInt(10)
      : 198.0 + random.nextInt(28);
  final p1 = _alongLine(line, min(drive, length));
  final shots = [Shot(from: tee, to: p1, club: first, onGreen: par == 3)];
  if (par == 3) return shots;
  final rest = p1.distanceTo(green);
  final club = par == 5 && rest > 230 ? Club.wood3 : _clubFor(rest);
  final carry = min(rest - 3, club.defaultMeters + random.nextInt(15) - 7.0);
  final t = carry / rest;
  final p2 = GeoPoint(
    p1.lat + (green.lat - p1.lat) * t,
    p1.lon + (green.lon - p1.lon) * t,
  );
  return [...shots, Shot(from: p1, to: p2, club: club, onGreen: par == 4)];
}

/// Der Standard-Schläger, dessen Distanz am besten zu [meters] passt.
Club _clubFor(double meters) => Club.standard.reduce(
  (a, b) => (a.defaultMeters - meters).abs() <= (b.defaultMeters - meters).abs()
      ? a
      : b,
);

/// Zehn frühere Runden, über drei Monate, mit sichtbarem Fortschritt
/// (von etwa +24 auf +13), danach heute +9 als Bestleistung.
List<Round> _history(CourseDetails course, CourseLayout layout, DateTime now) {
  final random = Random(7);
  return [
    for (var i = 0; i < 10; i++)
      () {
        final target = 24 - i - random.nextInt(3);
        final toPar = List.filled(18, 0);
        if (i > 3) toPar[random.nextInt(18)] = -1; // ab und zu ein Birdie
        var sum = toPar.fold(0, (a, b) => a + b);
        while (sum < target) {
          final k = random.nextInt(18);
          if (toPar[k] < 2) {
            toPar[k]++;
            sum++;
          }
        }
        final date = now.subtract(Duration(days: (10 - i) * 9 + 1));
        return _fill(
          _newRound(course, layout, date),
          toPar,
          layout: layout,
          random: random,
        );
      }(),
  ];
}

/// Punkt [meters] entlang der Spiellinie.
GeoPoint _alongLine(List<GeoPoint> line, double meters) {
  var left = meters;
  for (var i = 0; i < line.length - 1; i++) {
    final a = line[i], b = line[i + 1];
    final d = a.distanceTo(b);
    if (left <= d) {
      final t = left / d;
      return GeoPoint(a.lat + (b.lat - a.lat) * t, a.lon + (b.lon - a.lon) * t);
    }
    left -= d;
  }
  return line.last;
}
