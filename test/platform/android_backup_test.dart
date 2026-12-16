import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Parlo speichert nur lokal. Das Android-Backup (Google-Cloud und Umzug
// auf ein neues Handy) würde die Datenbank sonst mitnehmen.
void main() {
  const main = 'android/app/src/main';

  test('Manifest schaltet das Backup aus', () {
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('ab Android 12: weder Cloud-Backup noch Geräteübertragung', () {
    final rules = File('$main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final section in ['cloud-backup', 'device-transfer']) {
      final part = RegExp(
        '<$section>(.*?)</$section>',
        dotAll: true,
      ).firstMatch(rules)?.group(1);
      expect(part, isNotNull, reason: section);
      for (final domain in ['root', 'file', 'database', 'sharedpref']) {
        expect(
          part,
          contains('<exclude domain="$domain" path="."'),
          reason: '$section: $domain',
        );
      }
    }
  });
}
