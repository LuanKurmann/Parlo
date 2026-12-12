import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/course.dart';
import 'database.dart';
import 'osm/course_parser.dart';
import 'osm/overpass_client.dart';

/// Speichert und lädt Plätze aus OpenStreetMap.
///
/// [details] holt einen Platz aus der Datenbank. Ist er dort noch nicht,
/// wird er einmal aus OSM geladen und gespeichert. Danach geht alles
/// offline, auch auf dem Golfplatz ohne Empfang.
class CourseRepository {
  CourseRepository(this._db, {OverpassClient? overpass})
    : _overpass = overpass ?? OverpassClient();

  final AppDatabase _db;
  final OverpassClient _overpass;

  /// Schlüssel einer Anlage in der Datenbank.
  static String keyFor(List<String> osmIds) => osmIds.join(',');

  /// Gespeicherter Platz, oder null, wenn er noch nie geladen wurde.
  Future<CourseDetails?> loadSaved(List<String> osmIds) async {
    final row = await (_db.select(
      _db.courses,
    )..where((c) => c.osmKey.equals(keyFor(osmIds)))).getSingleOrNull();
    if (row == null) return null;
    return CourseDetails.fromJson(jsonDecode(row.data) as Map<String, dynamic>);
  }

  /// Gespeichert, sonst aus OSM laden und speichern.
  /// Wirft [OverpassException], wenn das Laden nicht klappt.
  Future<CourseDetails> details({
    required String name,
    required List<String> osmIds,
  }) async {
    final saved = await loadSaved(osmIds);
    if (saved != null) return saved;

    final course = await _fetch(name: name, osmIds: osmIds);
    await save(osmIds, course);
    return course;
  }

  /// "Neu laden": holt den Platz nochmals aus OSM, behält eigene
  /// Ergänzungen (siehe [CourseDetails.keepingEditsFrom]) und speichert.
  /// Wirft [OverpassException], wenn das Laden nicht klappt; dann bleibt
  /// der gespeicherte Stand, wie er war.
  Future<CourseDetails> reload({
    required String name,
    required List<String> osmIds,
  }) async {
    final fresh = await _fetch(name: name, osmIds: osmIds);
    final saved = await loadSaved(osmIds);
    final course = saved == null ? fresh : fresh.keepingEditsFrom(saved);
    await save(osmIds, course);
    return course;
  }

  /// Holt und liest einen Platz aus OSM. Jeder Fehler wird zur
  /// [OverpassException] mit einer Meldung für die App, auch unerwartete
  /// Daten, die der Parser nicht versteht.
  Future<CourseDetails> _fetch({
    required String name,
    required List<String> osmIds,
  }) async {
    final json = await _overpass.query(courseDetailsQuery(osmIds));
    try {
      return parseCourse(json, name: name, osmIds: osmIds);
    } on Object {
      throw const OverpassException(
        'Die Platzdaten aus OpenStreetMap sind fehlerhaft und konnten nicht '
        'gelesen werden.',
      );
    }
  }

  /// Speichert (oder ersetzt) einen Platz, z. B. nach dem Ergänzen von
  /// fehlenden Löchern.
  Future<void> save(List<String> osmIds, CourseDetails course) => _db
      .into(_db.courses)
      .insert(
        CoursesCompanion.insert(
          osmKey: keyFor(osmIds),
          name: course.name,
          data: jsonEncode(course.toJson()),
          fetchedAt: DateTime.now(),
        ),
        // Gibt es den Schlüssel schon, die Zeile ersetzen statt Fehler.
        mode: InsertMode.insertOrReplace,
      );
}
