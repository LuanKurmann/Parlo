import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/utils/format.dart';

void main() {
  test('formatToPar', () {
    expect(formatToPar(3), '+3');
    expect(formatToPar(0), '0');
    expect(formatToPar(-2), '-2');
  });
}
