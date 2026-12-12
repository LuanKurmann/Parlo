import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/club.dart';

void main() {
  test('Standard-Schläger per Schlüssel', () {
    expect(Club.standardByKey('iron7'), Club.iron7);
    expect(Club.standardByKey('custom:1'), isNull);
    expect(Club.standard, hasLength(13));
    expect(Club.standard.length, lessThanOrEqualTo(Club.maxInBag));
  });

  test('eigene Schläger: gleich bei gleichem Schlüssel', () {
    final a = Club.custom(id: 3, name: 'Holz 5', meters: 180);
    final b = Club.custom(id: 3, name: 'Holz 5', meters: 180);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.key, 'custom:3');
    expect(a.customId, 3);
    expect(Club.iron7.customId, isNull);
    expect(a.short, 'Hol');
  });
}
