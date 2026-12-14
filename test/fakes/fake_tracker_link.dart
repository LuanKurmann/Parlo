import 'dart:async';
import 'dart:typed_data';

import 'package:parlo/tracker/ble_tracker.dart';
import 'package:parlo/tracker/tracker_protocol.dart';

/// Tut so, als wäre es der ESP-Tracker (wie tracker_ble.c), ohne Bluetooth.
///
/// [drop]: welche Datenpakete (gezählt ab 1) "in der Luft" verloren gehen,
/// wie es bei Bluetooth ohne Einzel-Quittung vorkommt.
class FakeTrackerLink implements TrackerLink {
  FakeTrackerLink({
    this.version = '0.2.2',
    this.drop,
    this.maxWriteLength = 509,
    this.failOnEnd,
    Map<String, String>? rounds,
  }) : rounds = rounds ?? {};

  /// Fertige Runden auf der "SD-Karte" (Name → Text) und die schon
  /// übertragenen.
  final Map<String, String> rounds;
  final sentRounds = <String>[];

  /// Grösse eines Stücks bei "get" (beim echten Gerät MTU-abhängig).
  int partSize = 40;

  String version;
  final bool Function(int packet)? drop;
  @override
  final int maxWriteLength;

  /// Antwort auf "end" statt "ok", z. B. "error ESP_ERR_OTA_VALIDATE_FAILED".
  final String? failOnEnd;

  final _control = StreamController<String>.broadcast(sync: true);
  final statusController = StreamController<TrackerStatus>.broadcast(
    sync: true,
  );
  final _disconnected = Completer<void>();

  /// Was "geflasht" wurde.
  final received = BytesBuilder();
  int expected = 0;
  bool running = false;
  bool finished = false;
  int packets = 0;
  int resends = 0;
  int? _reportedGapAt;
  bool fastRequested = false;

  /// "begin" (Firmware) oder "course" (Platz) der letzten Übertragung.
  String? lastKind;

  @override
  Future<String> readInfo() async => '{"fw":"$version"}';

  @override
  Stream<TrackerStatus> get status => statusController.stream;

  @override
  Stream<String> get controlMessages => _control.stream;

  // Antworten kommen beim echten Gerät später an als der Schreibbefehl
  // zurückkehrt. Ein Microtask-Abstand bildet das nach.
  void _reply(String text) => scheduleMicrotask(() => _control.add(text));

  @override
  Future<void> writeControl(String command) async {
    if (command.startsWith('begin ') || command.startsWith('course ')) {
      lastKind = command.split(' ').first;
      expected = int.parse(command.split(' ').last);
      received.clear();
      running = true;
      _reply('ready');
    } else if (command == 'rounds') {
      _reply(['rounds', ...rounds.keys].join(' '));
    } else if (command.startsWith('get ')) {
      final args = command.split(' ');
      final text = rounds[args[1]];
      final offset = int.parse(args[2]);
      if (text == null) {
        _reply('error get');
      } else {
        final end = (offset + partSize).clamp(0, text.length);
        _reply(
          'part ${args[1]} $offset ${text.length} '
          '${text.substring(offset, end)}',
        );
      }
    } else if (command.startsWith('sent ')) {
      final name = command.substring(5);
      if (rounds.remove(name) != null) {
        sentRounds.add(name);
        _reply('sent $name');
      } else {
        _reply('error sent $name');
      }
    } else if (command == 'end') {
      if (!running || received.length != expected) {
        _reply('error incomplete');
      } else if (failOnEnd != null) {
        _reply(failOnEnd!);
      } else {
        finished = true;
        _reply('ok');
      }
      running = false;
    }
  }

  @override
  Future<void> writeData(Uint8List packet) async {
    packets++;
    if (drop?.call(packets) ?? false) return; // verloren
    if (!running) return;
    final offset = ByteData.sublistView(packet).getUint32(0, Endian.little);
    if (offset != received.length) {
      // Lücke oder alte Wiederholung: wie der ESP melden, wo wir stehen
      // (der ESP höchstens alle 0,3 s, hier einmal pro Stand)
      if (_reportedGapAt != received.length) {
        _reportedGapAt = received.length;
        resends++;
        _reply('resend ${received.length}');
      }
      return;
    }
    final before = received.length;
    received.add(packet.sublist(4));
    if (before ~/ 16384 != received.length ~/ 16384 ||
        received.length == expected) {
      _reply('ack ${received.length}');
    }
  }

  @override
  Future<void> preferFastConnection() async => fastRequested = true;

  @override
  Future<void> get disconnected => _disconnected.future;

  @override
  Future<void> disconnect() async {
    if (!_disconnected.isCompleted) _disconnected.complete();
  }
}

/// Bluetooth-Attrappe: "findet" die angegebenen Tracker.
class FakeTrackerBluetooth implements TrackerBluetooth {
  FakeTrackerBluetooth({
    this.allowed = true,
    Map<String, FakeTrackerLink>? trackers,
  }) : trackers = trackers ?? {'Parlo Tracker': FakeTrackerLink()};

  final bool allowed;
  final Map<String, FakeTrackerLink> trackers;

  @override
  Future<bool> prepare() async => allowed;

  @override
  Future<bool> isReady() async => allowed;

  @override
  Stream<TrackerSighting> scan() => Stream.fromIterable([
    for (final name in trackers.keys)
      TrackerSighting(id: name, name: name, rssi: -60),
  ]);

  @override
  Future<TrackerLink> connect(TrackerSighting tracker) async =>
      trackers[tracker.id]!;
}
