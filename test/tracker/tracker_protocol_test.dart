import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/tracker/tracker_protocol.dart';

import '../fakes/fake_tracker_link.dart';

Uint8List firmware(int length) =>
    Uint8List.fromList(List.generate(length, (i) => (i * 31 + 7) % 256));

void main() {
  group('compareVersions', () {
    test('vergleicht Zahl für Zahl, nicht als Text', () {
      expect(compareVersions('0.2.10', '0.2.9'), greaterThan(0));
      expect(compareVersions('0.2.2', '0.2.2'), 0);
      expect(compareVersions('0.1.9', '0.2.0'), lessThan(0));
      expect(compareVersions('1.0', '1.0.0'), 0);
    });
  });

  group('TrackerStatus', () {
    test('liest die Meldung des Trackers', () {
      final status = TrackerStatus.fromJson(
        '{"gps":true,"fix":true,"sats":7,"view":11,"lat":46.940167,'
        '"lon":7.418833,"bat":84,"mv":3990,"usb":false}',
      );
      expect(status.gpsResponding, isTrue);
      expect(status.fix, isTrue);
      expect(status.satellites, 7);
      expect(status.inView, 11);
      expect(status.latitude, closeTo(46.940167, 1e-9));
      expect(status.longitude, closeTo(7.418833, 1e-9));
      expect(status.batteryPercent, 84);
      expect(status.batteryMillivolts, 3990);
      expect(status.usbPower, isFalse);
    });

    test('ohne Fix keine Position, Akku -1 heisst unbekannt', () {
      final status = TrackerStatus.fromJson(
        '{"gps":false,"fix":false,"sats":0,"view":0,"lat":0.000000,'
        '"lon":0.000000,"bat":-1,"mv":0,"usb":true}',
      );
      expect(status.latitude, isNull);
      expect(status.batteryPercent, isNull);
      expect(status.batteryMillivolts, isNull);
    });

    test('fehlende Felder brechen nichts', () {
      final status = TrackerStatus.fromJson('{"fix":false}');
      expect(status.gpsResponding, isFalse);
      expect(status.satellites, 0);
    });
  });

  test('parseFirmwareVersion', () {
    expect(parseFirmwareVersion('{"fw":"0.2.2"}'), '0.2.2');
  });

  group('FirmwareUpdater', () {
    final fast = FirmwareUpdater(silence: const Duration(milliseconds: 20));

    test('überträgt die Firmware Byte für Byte', () async {
      final link = FakeTrackerLink();
      final data = firmware(100000);
      final progress = <double>[];
      await fast.run(link, data, onProgress: progress.add);
      expect(link.finished, isTrue);
      expect(link.received.toBytes(), data);
      expect(progress.last, 1.0);
    });

    test('flickt verlorene Pakete', () async {
      final link = FakeTrackerLink(drop: (n) => n % 7 == 0);
      final data = firmware(150001); // nicht durch die Stückgrösse teilbar
      await fast.run(link, data);
      expect(link.finished, isTrue);
      expect(link.received.toBytes(), data);
      expect(link.resends, greaterThan(0));
    });

    test('verlorenes letztes Paket wird nachgeschickt', () async {
      // 2 Pakete à 505 Bytes, das zweite geht verloren
      final link = FakeTrackerLink(drop: (n) => n == 2);
      final data = firmware(800);
      await fast.run(link, data);
      expect(link.received.toBytes(), data);
    });

    test('nach einer Pause ohne Quittung geht es weiter', () async {
      // Pakete 2 und 3 verloren; die Wiederholung von 2 auch
      final link = FakeTrackerLink(drop: (n) => n == 2 || n == 3 || n == 5);
      final data = firmware(3000);
      await fast.run(link, data);
      expect(link.received.toBytes(), data);
    });

    test('Fehler des Trackers bricht ab', () async {
      final link = FakeTrackerLink(failOnEnd: 'error ESP_ERR_OTA_VALIDATE');
      await expectLater(
        fast.run(link, firmware(5000)),
        throwsA(
          isA<TrackerUpdateException>().having(
            (e) => e.message,
            'message',
            'error ESP_ERR_OTA_VALIDATE',
          ),
        ),
      );
    });
  });
}
