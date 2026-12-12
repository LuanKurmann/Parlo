import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/data/course_catalog.dart';

void main() {
  test('liest das JSON-Format der Platzliste', () {
    const json = '''
      {"source": "© OpenStreetMap-Mitwirkende, ODbL", "courses": [
        {"name": "Golfpark Moossee", "place": "Münchenbuchsee",
         "lat": 47.02428, "lon": 7.45964,
         "osm": ["way/164019638", "way/335066640"]}
      ]}''';

    final course = CourseCatalog.parse(json).single;
    expect(course.name, 'Golfpark Moossee');
    expect(course.place, 'Münchenbuchsee');
    expect(course.latitude, 47.02428);
    expect(course.osmIds, hasLength(2));
  });

  // Die echte, mitgelieferte Datei: Lädt sie, und ist Moossee drin?
  test('mitgelieferte Liste enthält Schweizer Plätze', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final courses = await CourseCatalog().load();

    expect(courses.length, greaterThan(100));
    expect(courses.map((c) => c.name), contains('Golfpark Moossee'));
    // Jeder Platz liegt ungefähr in der Schweiz.
    for (final c in courses) {
      expect(c.latitude, inInclusiveRange(45.8, 47.9), reason: c.name);
      expect(c.longitude, inInclusiveRange(5.9, 10.5), reason: c.name);
    }
  });
}
