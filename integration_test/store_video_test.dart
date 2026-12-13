import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:parlo/models/geo_point.dart';
import 'package:parlo/widgets/aerial_layer.dart';

import 'store_demo.dart';

/// Spielt die Szenen für das App-Store-Vorschauvideo vor. KEIN normaler
/// Test.
///
/// Nur über `tool/marketing/record_video.sh` starten. Pro Szene ein Clip:
/// 1. Der Test meldet `PARLO_REC_START:<name>`.
/// 2. Das Skript startet `simctl io recordVideo` und legt `<name>.ready`
///    in [_dir] ab, sobald das erste Bild aufgenommen ist.
/// 3. Erst dann spielt der Test die Szene und meldet `PARLO_REC_STOP`.
///
/// Warum dieser Handschlag? Die Ausgaben des Tests kommen mit wechselnder
/// Verzögerung beim Skript an (0.2 bis über 1 s). Mit festen Zeitmarken
/// wären die Schnitte ungenau.
///
/// Achtung: Löscht alle Daten der App und deinstalliert sie danach. Nur auf
/// dem eigenen Simulator "Parlo Store" laufen lassen.
///
/// Nur mit `--dart-define=STORE_VIDEO=true` (setzt das Skript).
const _enabled = bool.fromEnvironment('STORE_VIDEO');

/// Ordner der Clips auf dem Mac (der Simulator darf ihn lesen).
const _dir = String.fromEnvironment('VIDEO_DIR');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Laufend zeichnen: Animationen sollen im Video flüssig laufen.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  // Taps wie vom echten Bildschirm (siehe _Finger). Test-Taps würden mit
  // einem Fadenkreuz markiert, das im Video zu sehen wäre.
  binding.shouldPropagateDevicePointerEvents = true;
  final finger = _Finger(binding);

  testWidgets('Store-Video', (tester) async {
    final semantics = tester.ensureSemantics();
    // Mit Animationen: Pfiff bewegt sich, Bildschirme gleiten ein.
    final demo = await StoreDemo.create(animations: true);
    final layout = demo.layout;

    // Nicht pumpAndSettle: Pfiff bewegt sich endlos, es würde nie fertig.
    // Echte Zeit warten genügt, die Bilder zeichnet Flutter dabei selbst.
    Future<void> tap(Finder finder, {bool last = false}) async =>
        finger.tap(tester.getCenter(await waitFor(tester, finder, last: last)));

    demo.gps.moveTo(layout.hole(6)!.tee);
    await demo.start(tester);
    await waitFor(tester, find.text('Runde fortsetzen  →'));
    await _wait(1500);

    // --- Home ---------------------------------------------------------
    await _record('home', () => _wait(2200));
    await tap(find.text('Runde fortsetzen  →'));

    // --- Scorecard: Birdie, Pfiff jubelt --------------------------------
    await waitFor(tester, find.bySemanticsLabel('Schlag weniger'));
    await _wait(800);
    await _record('scorecard', () async {
      await _wait(1000);
      await tap(find.bySemanticsLabel('Schlag weniger'));
      await _wait(2300);
    });

    // --- Karte: Loch 7, Ziel antippen -----------------------------------
    demo.gps.moveTo(demo.drive);
    await tap(find.text('Nächstes Loch'));
    await _wait(900);
    await tap(find.text('Karte'));
    final map = await waitFor(
      tester,
      find.bySemanticsLabel('Karte von Loch 7'),
    );
    // Luftbild-Kacheln einmal laden (bleiben im Speicher), damit es im
    // Video beim Umschalten sofort erscheint.
    await tap(find.byType(MapLayerButton));
    await _wait(5000);
    await tap(find.byType(MapLayerButton));
    await _wait(1200);
    await _record('map', () async {
      await _wait(900);
      // Ziel etwas oberhalb der Mitte: Distanzen dorthin erscheinen.
      final rect = tester.getRect(map);
      await finger.tap(rect.center.translate(0, -rect.height * 0.18));
      await _wait(2000);
    });

    // --- Luftbild -----------------------------------------------------
    await _record('aerial', () async {
      await _wait(600);
      await tap(find.byType(MapLayerButton));
      await _wait(2200);
    });

    // --- Zusammenfassung ------------------------------------------------
    // Neustart mit einer Runde auf Loch 18 (nicht im Video).
    await demo.prepareFinish();
    demo.gps.moveTo(layout.hole(18)!.green);
    await demo.start(tester);
    await tap(find.text('Runde fortsetzen  →'));
    await waitFor(tester, find.text('Runde beenden'));
    await _wait(1200);
    await _record('finish', () async {
      await _wait(700);
      await tap(find.text('Runde beenden'));
      await _wait(3300);
    });

    // --- Statistik, Profil, Plätze --------------------------------------
    await tap(find.text('Fertig'));
    await _wait(1000);
    await tap(find.text('Statistik'), last: true);
    await _wait(900);
    await _record('stats', () async {
      await _wait(1200);
      final list = tester.getCenter(find.byType(Scrollable).first);
      await finger.swipe(list, list.translate(0, -420));
      await _wait(1600);
    });

    await tap(find.text('Profil'), last: true);
    await _wait(900);
    await _record('profile', () => _wait(2600));

    demo.gps.moveTo(const GeoPoint(47.0243, 7.4596));
    await tap(find.text('Plätze'), last: true);
    await _wait(1200);
    await _record('courses', () => _wait(2400));

    semantics.dispose();
    await demo.db.close();
  }, skip: !_enabled);
}

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

/// Nimmt [scene] als Clip [name] auf (siehe Erklärung oben).
Future<void> _record(String name, Future<void> Function() scene) async {
  final ready = File('$_dir/$name.ready');
  // ignore: avoid_print
  print('PARLO_REC_START:$name');
  final end = DateTime.now().add(const Duration(seconds: 20));
  while (!ready.existsSync()) {
    if (DateTime.now().isAfter(end)) {
      throw StateError('Aufnahme $name startet nicht (fehlt $ready)');
    }
    await _wait(50);
  }
  await scene();
  // ignore: avoid_print
  print('PARLO_REC_STOP');
  // Warten, bis das Skript die Aufnahme beendet hat, bevor die nächste
  // Szene vorbereitet wird (sonst landet sie am Ende dieses Clips).
  final stopped = File('$_dir/$name.done');
  final until = DateTime.now().add(const Duration(seconds: 20));
  while (!stopped.existsSync() && DateTime.now().isBefore(until)) {
    await _wait(50);
  }
}

/// Ein "Finger", der wie der echte Bildschirm tippt und wischt.
///
/// Die Testumgebung zeichnet bei Test-Taps (`tester.tap`) ein Fadenkreuz
/// an die Stelle, das im Video zu sehen wäre. Ereignisse mit der Quelle
/// "device" bekommen keins; dank `shouldPropagateDevicePointerEvents`
/// erreichen sie die App trotzdem ganz normal.
class _Finger {
  _Finger(this.binding);

  final LiveTestWidgetsFlutterBinding binding;
  final _clock = Stopwatch()..start();
  var _id = 900;

  // Quelle "device" ist der Standard von handlePointerEventForSource.
  void _send(PointerEvent event) => binding.handlePointerEventForSource(event);

  Future<void> tap(Offset at) => swipe(at, at, steps: 1, ms: 90);

  /// Von [from] nach [to] wischen, in [ms] Millisekunden.
  Future<void> swipe(
    Offset from,
    Offset to, {
    int steps = 14,
    int ms = 220,
  }) async {
    final id = _id++;
    Duration now() => _clock.elapsed;
    _send(PointerAddedEvent(timeStamp: now(), device: id, position: from));
    _send(
      PointerDownEvent(
        timeStamp: now(),
        pointer: id,
        device: id,
        position: from,
      ),
    );
    var last = from;
    for (var i = 1; i <= steps; i++) {
      await _wait(ms ~/ steps);
      final p = Offset.lerp(from, to, i / steps)!;
      if (p != last) {
        _send(
          PointerMoveEvent(
            timeStamp: now(),
            pointer: id,
            device: id,
            position: p,
            delta: p - last,
          ),
        );
        last = p;
      }
    }
    _send(
      PointerUpEvent(timeStamp: now(), pointer: id, device: id, position: to),
    );
    _send(PointerRemovedEvent(timeStamp: now(), device: id, position: to));
  }
}
