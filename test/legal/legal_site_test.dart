import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/build_legal_site.dart';

void main() {
  test('Webseiten passen zu den Texten in der App', () {
    // Schlägt fehl, wenn legal_texts.dart geändert wurde, ohne die Seiten
    // neu zu erzeugen: dart run tool/build_legal_site.dart
    for (final MapEntry(key: name, value: html) in buildLegalSite().entries) {
      expect(
        File('site/$name').readAsStringSync(),
        html,
        reason: 'site/$name ist veraltet',
      );
    }
  });

  test('Datenschutz nennt Verantwortlichen und beide Server', () {
    final html = buildLegalSite()['index.html']!;
    expect(html, contains('Luan Kurmann'));
    expect(html, contains('overpass.private.coffee'));
    expect(html, contains('overpass.osm.ch'));
    expect(html, contains('wmts.geo.admin.ch'));
    expect(html, isNot(contains('<script')));
  });
}
