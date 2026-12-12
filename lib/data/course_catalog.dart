import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/course_summary.dart';

/// Die mitgelieferte Liste aller Schweizer Golfplätze.
///
/// Die Datei steckt in der App selbst ("Asset", eingetragen in
/// pubspec.yaml), deshalb braucht die Suche kein Internet.
/// Neu erzeugen: dart run tool/fetch_swiss_courses.dart
class CourseCatalog {
  CourseCatalog({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/courses_ch.json';

  final AssetBundle _bundle;

  /// Lädt und liest die Liste. Ist `async`, weil Assets nicht im
  /// Arbeitsspeicher liegen, sondern erst aus dem App-Paket gelesen werden.
  Future<List<CourseSummary>> load() async {
    final text = await _bundle.loadString(assetPath);
    return parse(text);
  }

  /// Getrennt von [load], damit Tests ohne Asset-Datei auskommen.
  static List<CourseSummary> parse(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return [
      for (final c in json['courses'] as List)
        CourseSummary.fromJson(c as Map<String, dynamic>),
    ];
  }
}
