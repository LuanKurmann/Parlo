import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/widgets/app_motion.dart';

void main() {
  Future<bool> disabledWith(
    WidgetTester tester, {
    required bool enabled,
    bool system = false,
  }) async {
    late bool disabled;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: system),
        child: AppMotion(
          enabled: enabled,
          child: Builder(
            builder: (context) {
              disabled = MediaQuery.disableAnimationsOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return disabled;
  }

  testWidgets('aus in der App schaltet Animationen ab', (tester) async {
    expect(await disabledWith(tester, enabled: true), isFalse);
    expect(await disabledWith(tester, enabled: false), isTrue);
  });

  testWidgets('"Bewegung reduzieren" am Handy gilt immer', (tester) async {
    expect(await disabledWith(tester, enabled: true, system: true), isTrue);
  });
}
