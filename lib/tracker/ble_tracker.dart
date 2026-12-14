import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

import 'tracker_protocol.dart';

/// Ein gefundener Tracker in der Nähe.
class TrackerSighting {
  const TrackerSighting({required this.id, required this.name, this.rssi});

  /// Kennung des Geräts (Android: MAC-Adresse, iOS: zufällige UUID).
  final String id;
  final String name;

  /// Signalstärke in dBm, näher bei 0 = näher dran.
  final int? rssi;
}

/// Suchen und Verbinden. Der Tracker-Bildschirm kennt nur diese
/// Schnittstelle; in Tests steckt eine Attrappe dahinter.
abstract class TrackerBluetooth {
  /// Fragt nach der Bluetooth-Erlaubnis. false = verweigert oder aus.
  Future<bool> prepare();

  /// Erlaubnis schon erteilt und Bluetooth an? Fragt nie nach (für die
  /// automatische Übertragung im Hintergrund).
  Future<bool> isReady();

  /// Liefert gefundene Tracker, bis man die Liste nicht mehr hört.
  Stream<TrackerSighting> scan();

  Future<TrackerLink> connect(TrackerSighting tracker);
}

/// Echtes Bluetooth über das Paket universal_ble.
class BleTrackerBluetooth implements TrackerBluetooth {
  @override
  Future<bool> prepare() async {
    try {
      await UniversalBle.requestPermissions();
    } catch (_) {
      return false; // Erlaubnis verweigert
    }
    final state = await UniversalBle.getBluetoothAvailabilityState();
    return state == AvailabilityState.poweredOn;
  }

  @override
  Future<bool> isReady() async {
    try {
      if (!await UniversalBle.hasPermissions()) return false;
      final state = await UniversalBle.getBluetoothAvailabilityState();
      return state == AvailabilityState.poweredOn;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<TrackerSighting> scan() {
    late StreamController<TrackerSighting> controller;
    StreamSubscription<BleDevice>? results;
    controller = StreamController<TrackerSighting>(
      onListen: () async {
        results = UniversalBle.scanStream.listen((device) {
          controller.add(
            TrackerSighting(
              id: device.deviceId,
              name: device.name ?? 'Parlo Tracker',
              rssi: device.rssi,
            ),
          );
        });
        try {
          // Nur Geräte mit unserem Dienst: Der Tracker schickt dessen UUID
          // in seiner Werbung mit.
          await UniversalBle.startScan(
            scanFilter: ScanFilter(withServices: [TrackerUuids.service]),
          );
        } catch (e) {
          controller.addError(e);
        }
      },
      onCancel: () async {
        await results?.cancel();
        await UniversalBle.stopScan();
      },
    );
    return controller.stream;
  }

  @override
  Future<TrackerLink> connect(TrackerSighting tracker) async {
    final id = tracker.id;
    await UniversalBle.connect(id, timeout: const Duration(seconds: 15));
    try {
      await UniversalBle.discoverServices(id);
      // Grosse Pakete (bis 512 Bytes Nutzlast): Firmware-Updates gehen so
      // ein Mehrfaches schneller. Das Handy kann weniger anbieten.
      var mtu = 23;
      try {
        mtu = await UniversalBle.requestMtu(id, 517);
      } catch (_) {
        // iOS handelt die MTU selbst aus; dort meldet die Funktion Fehler
        mtu = 185;
      }
      final link = _BleTrackerLink(id, mtu - 3);
      await link._start();
      return link;
    } catch (_) {
      await UniversalBle.disconnect(id);
      rethrow;
    }
  }
}

class _BleTrackerLink implements TrackerLink {
  _BleTrackerLink(this.id, this.maxWriteLength);

  final String id;
  @override
  final int maxWriteLength;

  final _disconnected = Completer<void>();
  StreamSubscription<bool>? _connection;

  Future<void> _start() async {
    _connection = UniversalBle.connectionStream(id).listen((connected) {
      if (!connected && !_disconnected.isCompleted) _disconnected.complete();
    });
    await UniversalBle.subscribeNotifications(
      id,
      TrackerUuids.service,
      TrackerUuids.status,
    );
    await UniversalBle.subscribeNotifications(
      id,
      TrackerUuids.service,
      TrackerUuids.otaControl,
    );
  }

  Stream<String> _texts(String characteristic) =>
      UniversalBle.characteristicValueStream(
        id,
        characteristic,
      ).map((bytes) => utf8.decode(bytes, allowMalformed: true));

  @override
  Future<String> readInfo() async => utf8.decode(
    await UniversalBle.read(id, TrackerUuids.service, TrackerUuids.info),
  );

  @override
  Stream<TrackerStatus> get status =>
      _texts(TrackerUuids.status).map(TrackerStatus.fromJson);

  @override
  Stream<String> get controlMessages => _texts(TrackerUuids.otaControl);

  @override
  Future<void> writeControl(String command) => UniversalBle.write(
    id,
    TrackerUuids.service,
    TrackerUuids.otaControl,
    Uint8List.fromList(utf8.encode(command)),
  );

  @override
  Future<void> writeData(Uint8List packet) => UniversalBle.write(
    id,
    TrackerUuids.service,
    TrackerUuids.otaData,
    packet,
    withoutResponse: true,
  );

  @override
  Future<void> preferFastConnection() async {
    if (!Platform.isAndroid) return; // iOS entscheidet selbst
    try {
      await UniversalBle.requestConnectionPriority(
        id,
        BleConnectionPriority.highPerformance,
      );
    } catch (_) {
      // Nicht schlimm, dann dauert es länger
    }
  }

  @override
  Future<void> get disconnected => _disconnected.future;

  @override
  Future<void> disconnect() async {
    await _connection?.cancel();
    try {
      await UniversalBle.disconnect(id);
    } finally {
      if (!_disconnected.isCompleted) _disconnected.complete();
    }
  }
}
