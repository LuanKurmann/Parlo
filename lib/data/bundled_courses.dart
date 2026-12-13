import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/course.dart';
import 'course_files.dart';

/// Platzdetails, die mit der App ausgeliefert werden (assets/course_details,
/// erzeugt von tool/fetch_course_details.dart).
///
/// So öffnet sich ein Platz sofort und auch offline, ohne Server.
class BundledCourses {
  BundledCourses({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  /// Details der Anlage, oder null, wenn sie nicht mitgeliefert ist (z. B.
  /// ein Platz, der erst nach dem letzten Download in OSM dazukam).
  Future<CourseDetails?> load(List<String> osmIds) async {
    final ByteData data;
    try {
      data = await _bundle.load('$courseDetailsDir/${courseFileFor(osmIds)}');
    } on FlutterError {
      return null; // Datei gibt es nicht
    }
    // Die Dateien sind mit gzip gepackt (etwa ein Viertel der Grösse).
    final text = utf8.decode(gzip.decode(data.buffer.asUint8List()));
    return CourseDetails.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
