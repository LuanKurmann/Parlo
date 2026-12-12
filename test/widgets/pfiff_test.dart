import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/widgets/pfiff.dart';

void main() {
  Widget host(PfiffMood mood, {bool reduceMotion = false}) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: Center(child: Pfiff(mood: mood, size: 150)),
  );

  testWidgets('zeichnet jede Stimmung ohne Fehler', (tester) async {
    for (final mood in PfiffMood.values) {
      await tester.pumpWidget(host(mood));
      expect(tester.takeException(), isNull, reason: mood.name);
    }
    expect(tester.getSize(find.byType(Pfiff)), const Size(150, 157.5));
  });

  group('mit Animation', () {
    // Für diese Tests die Animation einschalten, danach wieder aus.
    setUp(() => Pfiff.animationsEnabled = true);
    tearDown(() => Pfiff.animationsEnabled = false);

    testWidgets('läuft und wechselt Stimmungen fliessend', (tester) async {
      await tester.pumpWidget(host(PfiffMood.happy));
      // Ein paar Sekunden abspielen (inklusive Blinzeln).
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.hasRunningAnimations, isTrue);

      // Mitten im Wechsel und danach: keine Fehler.
      await tester.pumpWidget(host(PfiffMood.cheer));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(host(PfiffMood.sleep));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);

      // Widget entfernen: Der Ticker muss sauber gestoppt werden,
      // sonst meldet der Test einen Fehler.
      await tester.pumpWidget(const SizedBox());
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('"Bewegung reduzieren" hält Pfiff still', (tester) async {
      await tester.pumpWidget(host(PfiffMood.cheer, reduceMotion: true));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
