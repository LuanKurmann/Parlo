import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/widgets/aerial_layer.dart';

import 'store_demo.dart';

/// Nimmt die Bilder für den App Store auf. KEIN normaler Test.
///
/// Nur über `tool/marketing/take_screenshots.sh` starten: Das Skript
/// liest die Zeilen `PARLO_SHOT:<name>` mit und macht dann mit
/// `xcrun simctl` ein echtes Bildschirmfoto.
///
/// Achtung: Löscht alle Daten der App und deinstalliert sie danach. Nur auf
/// dem eigenen Simulator "Parlo Store" laufen lassen.
///
/// Nur mit `--dart-define=STORE_SCREENSHOTS=true` (setzt das Skript).
/// Sonst würde `flutter test integration_test` diese Datei mitlaufen lassen.
const _enabled = bool.fromEnvironment('STORE_SCREENSHOTS');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Bilder laufend zeichnen, auch während wir warten (Luftbild-Kacheln).
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('Store-Screenshots', (tester) async {
    // Knöpfe wie "Schlag weniger" findet der Test über ihre Beschriftung
    // für Screenreader. Die gibt es nur, wenn die Semantik an ist.
    final semantics = tester.ensureSemantics();
    final demo = await StoreDemo.create(animations: false);
    final layout = demo.layout;

    Future<void> tap(Finder finder, {bool last = false}) async {
      try {
        await tester.tap(await waitFor(tester, finder, last: last));
      } on StateError {
        await _shot('fehler'); // zeigt, was stattdessen zu sehen ist
        rethrow;
      }
      await _settle(tester);
    }

    // GPS an den Abschlag von Loch 6, damit "Bis Grün" stimmt.
    demo.gps.moveTo(layout.hole(6)!.tee);
    await demo.start(tester);
    await _settle(tester);

    // --- Scorecard: Birdie auf Loch 6 -----------------------------------
    await tap(find.text('Runde fortsetzen  →'));
    await tap(find.bySemanticsLabel('Schlag weniger'));
    await _shot('02_scorecard');

    // --- Karte: Loch 7 mit Drive ----------------------------------------
    demo.gps.moveTo(demo.drive);
    await tap(find.text('Nächstes Loch'));
    await tap(find.text('Karte'));
    await _shot('01_map');
    await tap(find.byType(MapLayerButton));
    await Future<void>.delayed(const Duration(seconds: 6)); // Kacheln
    await _shot('03_map_aerial');

    // --- Zusammenfassung: Runde auf Loch 18 beenden ---------------------
    await demo.prepareFinish();
    demo.gps.moveTo(layout.hole(18)!.green);
    await demo.start(tester);
    await _settle(tester);
    await tap(find.text('Runde fortsetzen  →'));
    await tap(find.text('Runde beenden'));
    await _shot('04_summary');

    // --- Tabs ----------------------------------------------------------
    await tap(find.text('Fertig'));
    await _shot('05_home');
    await tap(find.text('Statistik'), last: true);
    await _shot('06_stats');
    await tap(find.text('Profil'), last: true);
    await _shot('07_profile');
    demo.gps.moveTo(const GeoPoint(47.0243, 7.4596));
    await tap(find.text('Plätze'), last: true);
    await Future<void>.delayed(const Duration(seconds: 2));
    await _shot('08_courses');

    semantics.dispose();
    await demo.db.close();
  }, skip: !_enabled);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  // Kurz echte Zeit laufen lassen (Datenbank, Bilder).
  await Future<void>.delayed(const Duration(milliseconds: 800));
  await tester.pumpAndSettle();
}

/// Bittet das Skript um ein Bildschirmfoto und wartet, bis es fertig ist.
Future<void> _shot(String name) async {
  // ignore: avoid_print
  print('PARLO_SHOT:$name');
  await Future<void>.delayed(const Duration(seconds: 3));
}
