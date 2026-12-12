import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/utils/format.dart';

void main() {
  test('formatToPar', () {
    expect(formatToPar(3), '+3');
    expect(formatToPar(0), '0');
    expect(formatToPar(-2), '-2');
  });

  test('formatDateLong', () {
    expect(formatDateLong(DateTime(2026, 12, 12)), 'Samstag, 12. Dezember');
    expect(formatDateLong(DateTime(2026, 3, 2)), 'Montag, 2. März');
    expect(formatDateLong(DateTime(2026, 3, 1)), 'Sonntag, 1. März');
  });

  test('formatRoundDate', () {
    final now = DateTime(2026, 3, 1, 15, 30);
    expect(formatRoundDate(DateTime(2026, 3, 1, 8), now: now), 'Heute');
    expect(formatRoundDate(DateTime(2026, 2, 28, 18), now: now), 'Gestern');
    expect(formatRoundDate(DateTime(2026, 2, 27), now: now), 'Fr, 27. Feb.');
  });
}
