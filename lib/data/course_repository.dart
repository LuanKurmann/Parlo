import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:drift/drift.dart';

import '../models/course.dart';
import 'bundled_courses.dart' show BundledCourses;
import 'database.dart';
import 'osm/course_parser.dart';
import 'osm/overpass_client.dart';

/// Speichert und lädt Plätze aus OpenStreetMap.
///
/// [details] sucht einen Platz der Reihe nach:
/// 1. in der Datenbank (schon geöffnet oder ergänzt),
/// 2. in den mitgelieferten Daten ([bundled]), ohne Internet,
/// 3. erst dann bei OSM (Platz ist neuer als die App-Version).
class CourseRepository {
  // `this._bundled`: privates Feld, aber von aussen heisst der Parameter
  // einfach `bundled` (neuere Dart-Versionen erlauben das).
  CourseRepository(this._db, {OverpassClient? overpass, this._bundled})
    : _overpass = overpass ?? OverpassClient();

  final AppDatabase _db;
  final OverpassClient _overpass;

  /// Mitgelieferte Details (in der App: [BundledCourses.load]).
  /// null = keine (z. B. in Tests).
  final Future<CourseDetails?> Function(List<String> osmIds)? _bundled;

  /// Schlüssel einer Anlage in der Datenbank.
  static String keyFor(List<String> osmIds) => osmIds.join(',');

  /// Gespeicherter Platz, oder null, wenn er noch nie geladen wurde oder
  /// sich nicht mehr lesen lässt.
  Future<CourseDetails?> loadSaved(List<String> osmIds) async {
    final row = await (_db.select(
      _db.courses,
    )..where((c) => c.osmKey.equals(keyFor(osmIds)))).getSingleOrNull();
    if (row == null) return null;
    try {
      return CourseDetails.fromJson(
        jsonDecode(row.data) as Map<String, dynamic>,
      );
    } catch (error) {
      // Kaputt gespeichert (oder von einer neueren App-Version mit
      // unbekannten Werten): lieber die mitgelieferten Daten oder eine
      // Runde ohne Karte als ein Absturz.
      debugPrint('Parlo: Platz ${keyFor(osmIds)} nicht lesbar: $error');
      return null;
    }
  }

  /// Gespeichert, sonst mitgeliefert, nie übers Netz. Für Runden: Karte
  /// und Distanzen dürfen nicht auf eine Overpass-Abfrage warten.
  /// null = Platz weder gespeichert noch mitgeliefert.
  Future<CourseDetails?> loadLocal(List<String> osmIds) async =>
      await loadSaved(osmIds) ?? await _bundled?.call(osmIds);

  /// Gespeichert, sonst aus OSM laden und speichern.
  /// Wirft [OverpassException], wenn das Laden nicht klappt.
  Future<CourseDetails> details({
    required String name,
    required List<String> osmIds,
  }) async {
    final saved = await loadSaved(osmIds);
    if (saved != null) return saved;
    // Mitgeliefert: nicht speichern. Erst eigene Ergänzungen landen in
    // der Datenbank; bis dahin liefert die nächste App-Version frischere
    // Daten.
    if (await _bundled?.call(osmIds) case final bundled?) return bundled;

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
    // OSM liefert gar keine Löcher mehr (z. B. Umriss gelöscht oder
    // kaputt): nicht den guten Stand überschreiben.
    if (fresh.layouts.isEmpty) {
      throw const OverpassException(
        'In OpenStreetMap sind für diesen Platz gerade keine Löcher '
        'eingetragen. Deine Daten bleiben, wie sie waren.',
      );
    }
    final saved = await loadLocal(osmIds);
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
