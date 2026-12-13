// Lädt die Details aller Plätze aus assets/courses_ch.json aus
// OpenStreetMap und legt sie komprimiert nach assets/course_details/.
// Die App liefert sie mit: Plätze öffnen sich dann sofort und offline,
// ohne dass beim Öffnen ein Server gefragt wird.
//
// Ausführen (dauert: ein Platz nach dem anderen, mit Pausen):
//   dart run tool/fetch_course_details.dart          fehlende holen
//   dart run tool/fetch_course_details.dart --all    alle neu holen
//
// Fragt nur overpass.osm.ch (Swiss OpenStreetMap Association), schonend:
// eine Abfrage nach der anderen. Daten: © OpenStreetMap-Mitwirkende, ODbL.
import 'dart:convert';
import 'dart:io';

import 'package:parlo/data/course_files.dart';
import 'package:parlo/data/osm/course_parser.dart';
import 'package:parlo/data/osm/overpass_client.dart';

Future<void> main(List<String> args) async {
  final all = args.contains('--all');
  final catalog = jsonDecode(
    File('assets/courses_ch.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final courses = (catalog['courses'] as List).cast<Map<String, dynamic>>();
  Directory(courseDetailsDir).createSync(recursive: true);

  final client = OverpassClient(
    servers: const ['https://overpass.osm.ch/api/interpreter'],
    firstDelay: const Duration(seconds: 20),
    // Grosse Plätze (z. B. Interlaken) brauchen auf dem Server länger als
    // die 90 Sekunden, die sich die App gönnt.
    requestTimeout: const Duration(seconds: 320),
  );
  final failed = <String>[];
  for (final (i, c) in courses.indexed) {
    final name = c['name'] as String;
    final osmIds = (c['osm'] as List).cast<String>();
    final file = File('$courseDetailsDir/${courseFileFor(osmIds)}');
    if (!all && file.existsSync()) continue;
    stdout.write('${i + 1}/${courses.length} $name … ');
    try {
      final json = await client.query(
        courseDetailsQuery(osmIds, serverSeconds: 300),
      );
      final details = parseCourse(json, name: name, osmIds: osmIds);
      file.writeAsBytesSync(
        gzip.encode(utf8.encode(jsonEncode(details.toJson()))),
      );
      stdout.writeln('${file.lengthSync() ~/ 1024} KB');
    } on OverpassException catch (e) {
      stdout.writeln('FEHLER: ${e.message}');
      failed.add(name);
    }
    // Den Server schonen.
    await Future<void>.delayed(const Duration(seconds: 3));
  }
  client.close();
  stdout.writeln(
    failed.isEmpty
        ? 'Fertig.'
        : 'Fertig, ohne ${failed.length}: ${failed.join(', ')}. '
              'Nochmals starten holt nur die fehlenden.',
  );
}
