import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/course.dart';
import 'package:parlo/models/course_tee.dart';
import 'package:parlo/models/geo_point.dart';

void main() {
  const line = [GeoPoint(47, 7.5), GeoPoint(47.001, 7.5)]; // 111 m
  CourseLayout layout({List<CourseTee> tees = const []}) => CourseLayout(
    name: '18 Loch',
    boundary: const [],
    tees: tees,
    holes: [
      for (var n = 1; n <= 9; n++) CourseHole(number: n, par: 4, line: line),
    ],
  );

  test('Abschlag als JSON hin und zurück', () {
    const tee = CourseTee(name: '58', lengths: {1: 321, 12: 151});
    const yellow = CourseTee(name: 'Gelb', color: TeeColor.yellow);
    // Über echten JSON-Text: Schlüssel werden dort zu Text.
    CourseTee roundTrip(CourseTee t) => CourseTee.fromJson(
      jsonDecode(jsonEncode(t.toJson())) as Map<String, dynamic>,
    );
    final back = roundTrip(tee);
    expect((back.name, back.color), ('58', null));
    expect(back.lengths, {1: 321, 12: 151});
    expect(roundTrip(yellow).color, TeeColor.yellow);
    // Kurz: ohne Farbe und Längen nur der Name.
    expect(const CourseTee(name: '54').toJson(), {'name': '54'});
  });

  test('Name: Gross/klein und Leerzeichen zählen nicht', () {
    const tee = CourseTee(name: 'Gelb');
    expect(tee.isNamed(' gelb '), isTrue);
    expect(tee.isNamed('Rot'), isFalse);
    expect(layout(tees: [tee]).tee('GELB'), same(tee));
    expect(layout(tees: [tee]).tee(null), isNull);
  });

  test('eigene Länge setzen und wieder entfernen', () {
    final tee = const CourseTee(name: '58').withLength(3, 480);
    expect(tee.lengths, {3: 480});
    expect(tee.withLength(3, 470).lengths, {3: 470});
    expect(tee.withLength(3, null).lengths, isEmpty);
  });

  test('Länge je Abschlag, sonst die des Lochs', () {
    final tee = const CourseTee(name: '58').withLength(1, 321);
    final l = layout(tees: [tee]);
    expect(l.lengthFor(1, tee), 321);
    expect(l.lengthFor(2, tee), 111); // keine eigene: aus der Linie
    expect(l.lengthFor(1, null), 111);
    expect(l.lengthFor(10, tee), isNull); // Loch gibt es nicht
    expect(l.lengthMetersFrom(tee), 321 + 8 * 111);
    expect(l.lengthMetersFrom(null), 9 * 111);
  });

  test('anlegen, umbenennen, löschen', () {
    var l = layout();
    l = l.withTee(const CourseTee(name: '58'));
    l = l.withTee(const CourseTee(name: '54'));
    expect([for (final t in l.tees) t.name], ['58', '54']);
    l = l.withTee(
      l.tee('58')!.withLength(1, 300).renamed(' 60 ', null),
      oldName: '58',
    );
    expect([for (final t in l.tees) t.name], ['60', '54']);
    expect(l.tee('60')!.lengths, {1: 300});
    l = l.withoutTee('54');
    expect([for (final t in l.tees) t.name], ['60']);
    // Ein Loch ändern behält die Abschläge.
    expect(l.withHole(const CourseHole(number: 1, par: 5)).tees, l.tees);
  });

  test('Platz mit Abschlägen als JSON; alte Plätze ohne', () {
    final l = layout(
      tees: [
        const CourseTee(name: '58', lengths: {1: 300}),
      ],
    );
    final back = CourseLayout.fromJson(
      jsonDecode(jsonEncode(l.toJson())) as Map<String, dynamic>,
    );
    expect(back.tees.single.name, '58');
    expect(back.tees.single.lengths, {1: 300});
    expect(layout().toJson().containsKey('tees'), isFalse);
    expect(CourseLayout.fromJson(layout().toJson()).tees, isEmpty);
  });

  test('Neu laden behält die Abschläge', () {
    CourseDetails details(CourseLayout l) =>
        CourseDetails(name: 'Moossee', layouts: [l], features: const []);
    final old = details(layout(tees: [const CourseTee(name: '58')]));
    final merged = details(layout()).keepingEditsFrom(old);
    expect(merged.layouts.single.tees.single.name, '58');
  });
}
