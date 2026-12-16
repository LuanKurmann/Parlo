import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Parlo speichert nur lokal. Die Datenbank liegt (drift_flutter) im
// Documents-Ordner der App, und den sichert iOS sonst ins iCloud-Backup.
// Swift lässt sich hier nicht kompilieren, deshalb prüft der Test den
// Quelltext.
void main() {
  final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();

  test('Documents-Ordner ist vom iCloud-Backup ausgenommen', () {
    expect(delegate, contains('.documentDirectory'));
    expect(delegate, contains('isExcludedFromBackup = true'));
  });

  test('gleich beim Start, vor Flutter', () {
    final start = RegExp(
      r'didFinishLaunchingWithOptions[^{]*\{(.*?)return super',
      dotAll: true,
    ).firstMatch(delegate)?.group(1);
    expect(start, contains('excludeDocumentsFromBackup()'));
  });
}
