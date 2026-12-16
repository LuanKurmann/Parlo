import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course_summary.dart';
import 'package:parlo/models/geo_point.dart';

void main() {
  const moossee = CourseSummary(
    name: 'Golfpark Moossee',
    place: 'Münchenbuchsee',
    latitude: 47.02,
    longitude: 7.46,
    osmIds: ['way/164019638', 'way/335066640'],
  );
  const dolder = CourseSummary(
    name: 'Dolder Golfclub Zürich',
    place: 'Zürich',
    latitude: 47.37,
    longitude: 8.57,
    osmIds: ['way/15459593'],
  );
  const all = [dolder, moossee];

  test('findet nach Name und Ort, ohne Gross-/Kleinschreibung', () {
    expect(searchCourses(all, 'moos'), [moossee]);
    expect(searchCourses(all, 'MÜNCHEN'), [moossee]);
  });

  test('Umlaute und Akzente sind egal', () {
    expect(searchCourses(all, 'zurich'), [dolder]);
    expect(searchCourses(all, 'munchenbuchsee'), [moossee]);
  });

  test('ue/oe/ae statt Umlaut wie auf Tastaturen ohne ü', () {
    expect(searchCourses(all, 'zuerich'), [dolder]);
    expect(searchCourses(all, 'Muenchenbuchsee'), [moossee]);
    // Ein echtes "ue" im Namen bleibt findbar, auch in Teilen.
    const neuenkirch = CourseSummary(
      name: 'Golf Sempachersee',
      place: 'Neuenkirch',
      latitude: 47.1,
      longitude: 8.2,
      osmIds: ['way/1'],
    );
    expect(searchCourses([neuenkirch], 'enkirch'), [neuenkirch]);
    expect(searchCourses([neuenkirch], 'neuen'), [neuenkirch]);
  });

  test('mehrere Wörter in beliebiger Reihenfolge', () {
    expect(searchCourses(all, 'zürich dolder'), [dolder]);
    expect(searchCourses(all, 'golf'), all);
    expect(searchCourses(all, 'golf bern'), isEmpty);
  });

  test('leere Suche zeigt alle Plätze', () {
    expect(searchCourses(all, '  '), all);
  });

  test('nach Entfernung sortieren', () {
    const bern = GeoPoint(46.95, 7.45);
    expect(sortByDistance(all, bern), [moossee, dolder]);
    const zuerich = GeoPoint(47.37, 8.54);
    expect(sortByDistance(all, zuerich), [dolder, moossee]);
  });
}
