import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/models/settings.dart';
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

  test('formatDistance in Meter und Yards', () {
    expect(formatDistance(342, DistanceUnit.meters), '342 m');
    expect(formatDistance(342, DistanceUnit.yards), '374 yd'); // 374.02
    expect(formatDistance(100, DistanceUnit.yards), '109 yd'); // 109.36
    expect(formatDistance(0, DistanceUnit.yards), '0 yd');
    // Genaue Meter: 100.4 m = 109.80 yd → 110, nicht über 100 m → 109.
    expect(formatDistance(100.4, DistanceUnit.yards), '110 yd');
  });

  test('formatTravelDistance in km oder Meilen', () {
    expect(formatTravelDistance(4230, DistanceUnit.meters), '4.2 km');
    expect(formatTravelDistance(23400, DistanceUnit.meters), '23 km');
    expect(formatTravelDistance(800, DistanceUnit.meters), '0.8 km');
    expect(formatTravelDistance(4230, DistanceUnit.yards), '2.6 mi');
  });
}
