import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/legal/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Schrift und Datenquellen stehen auf der Lizenzseite', () async {
    registerLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    String textOf(String package) => entries
        .where((e) => e.packages.contains(package))
        .expand((e) => e.paragraphs)
        .map((p) => p.text)
        .join('\n');

    expect(textOf('Plus Jakarta Sans'), contains('SIL Open Font License'));
    expect(textOf('OpenStreetMap'), contains('ODbL'));
    expect(textOf('swisstopo SWISSIMAGE'), contains('© swisstopo'));
  });
}
