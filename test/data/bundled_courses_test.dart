import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/bundled_courses.dart';
import 'package:parlo/models/course.dart';

/// Asset-Bündel mit einer einzigen Datei.
class _OneFileBundle extends CachingAssetBundle {
  _OneFileBundle(this.path, this.bytes);

  final String path;
  final List<int> bytes;

  @override
  Future<ByteData> load(String key) async {
    if (key != path) throw FlutterError('Kein Asset: $key');
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

void main() {
  const course = CourseDetails(name: 'Testplatz', layouts: [], features: []);
  final gz = gzip.encode(utf8.encode(jsonEncode(course.toJson())));

  test('liest die gepackte Datei der Anlage', () async {
    final bundled = BundledCourses(
      bundle: _OneFileBundle(
        'assets/course_details/way-1_relation-2.json.gz',
        gz,
      ),
    );
    final loaded = await bundled.load(const ['way/1', 'relation/2']);
    expect(loaded?.name, 'Testplatz');
  });

  test('nicht mitgeliefert: null', () async {
    final bundled = BundledCourses(bundle: _OneFileBundle('x', gz));
    expect(await bundled.load(const ['way/9']), isNull);
  });
}
