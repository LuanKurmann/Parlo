import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Sprache zwischen App und ESP-Tracker (Gegenstück zu
/// hardware/tracker/main/tracker_ble.c). Hier steht nichts über Bluetooth
/// selbst: Das erledigt eine [TrackerLink]. So lässt sich alles ohne echtes
/// Gerät testen.
class TrackerUuids {
  static const service = '9f3c0001-2b6d-4e1a-9c55-7061726c6f00';
  static const info = '9f3c0002-2b6d-4e1a-9c55-7061726c6f00';
  static const status = '9f3c0003-2b6d-4e1a-9c55-7061726c6f00';
  static const otaControl = '9f3c0004-2b6d-4e1a-9c55-7061726c6f00';
  static const otaData = '9f3c0005-2b6d-4e1a-9c55-7061726c6f00';
}

/// Was der Tracker jede Sekunde meldet (JSON vom Status-Kanal).
class TrackerStatus {
  const TrackerStatus({
    required this.gpsResponding,
    required this.fix,
    required this.satellites,
    required this.inView,
    this.latitude,
    this.longitude,
    this.batteryPercent,
    this.batteryMillivolts,
    required this.usbPower,
    this.courseName,
    this.hole,
  });

  /// Antwortet das GPS-Modul überhaupt?
  final bool gpsResponding;
  final bool fix;

  /// Satelliten, die für die Position genutzt werden.
  final int satellites;

  /// Satelliten in Sicht (auch ohne Fix).
  final int inView;

  /// Position, nur mit Fix.
  final double? latitude;
  final double? longitude;

  /// null = noch nicht gemessen.
  final int? batteryPercent;
  final int? batteryMillivolts;
  final bool usbPower;

  /// Aktiver Platz auf dem Tracker und das angezeigte Loch (null = keiner).
  final String? courseName;
  final int? hole;

  /// Liest die Meldung. Unbekannte oder fehlende Felder gelten als
  /// "nichts", damit eine neuere Firmware die App nicht stolpern lässt.
  factory TrackerStatus.fromJson(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    final fix = json['fix'] == true;
    final percent = (json['bat'] as num?)?.toInt();
    final millivolts = (json['mv'] as num?)?.toInt();
    return TrackerStatus(
      gpsResponding: json['gps'] == true,
      fix: fix,
      satellites: (json['sats'] as num?)?.toInt() ?? 0,
      inView: (json['view'] as num?)?.toInt() ?? 0,
      latitude: fix ? (json['lat'] as num?)?.toDouble() : null,
      longitude: fix ? (json['lon'] as num?)?.toDouble() : null,
      batteryPercent: percent == null || percent < 0 ? null : percent,
      batteryMillivolts: millivolts == null || millivolts <= 0
          ? null
          : millivolts,
      usbPower: json['usb'] == true,
      courseName: json['course'] as String?,
      hole: (json['hole'] as num?)?.toInt(),
    );
  }
}

/// Version aus dem Info-Kanal: `{"fw":"0.2.2"}`.
String parseFirmwareVersion(String infoJson) =>
    (jsonDecode(infoJson) as Map<String, dynamic>)['fw'] as String;

/// Vergleicht Versionen wie "0.2.10" und "0.2.9" Zahl für Zahl (als Text
/// wäre "0.2.10" kleiner). Negativ: a ist älter, 0: gleich, positiv: neuer.
int compareVersions(String a, String b) {
  List<int> parts(String v) =>
      v.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final pa = parts(a), pb = parts(b);
  for (var i = 0; i < max(pa.length, pb.length); i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x - y;
  }
  return 0;
}

/// Eine bestehende Verbindung zu einem Tracker.
abstract class TrackerLink {
  /// Info-Kanal lesen (JSON mit der Firmware-Version).
  Future<String> readInfo();

  /// Status-Meldungen, etwa jede Sekunde.
  Stream<TrackerStatus> get status;

  /// Antworten des Update-Kanals ("ready", "ack 16384", "resend 512", "ok" ...).
  Stream<String> get controlMessages;

  Future<void> writeControl(String command);

  /// Ein Paket an den Daten-Kanal, ohne Einzel-Quittung.
  Future<void> writeData(Uint8List packet);

  /// Grösste Nutzlast eines Pakets (ausgehandelte MTU minus 3 Bytes).
  int get maxWriteLength;

  /// Vor einem Update: schnellere Verbindung erbitten (nur Android).
  Future<void> preferFastConnection();

  /// Meldet, wenn die Verbindung abreisst.
  Future<void> get disconnected;

  Future<void> disconnect();
}

class TrackerUpdateException implements Exception {
  TrackerUpdateException(this.message);
  final String message;
  @override
  String toString() => 'Update fehlgeschlagen: $message';
}

/// Schickt eine Firmware an den Tracker.
///
/// Ablauf: `begin <Bytes>` → Tracker sagt "ready". Dann Pakete ohne
/// Einzel-Quittung, jedes mit seiner Position (4 Bytes) vorne dran. Der
/// Tracker meldet alle 16 KB `ack <Bytes>` und bei einer Lücke
/// `resend <Bytes>`; dann geht es dort weiter. Hört man eine Weile nichts,
/// geht es ab der letzten Quittung weiter. Am Schluss "end" → "ok", der
/// Tracker prüft die Firmware und startet neu.
class FirmwareUpdater {
  FirmwareUpdater({
    this.window = 32768,
    this.silence = const Duration(seconds: 2),
    this.answerTimeout = const Duration(seconds: 15),
    this.stallLimit = 10,
  });

  /// So viele Bytes darf man den Quittungen voraus sein.
  final int window;

  /// So lange auf eine Quittung warten, bevor man ab der letzten neu schickt.
  final Duration silence;

  /// So lange auf "ready" bzw. "ok" warten.
  final Duration answerTimeout;

  /// So oft hintereinander ohne Fortschritt warten, dann aufgeben.
  final int stallLimit;

  /// Schickt [firmware]. [onProgress] bekommt 0.0 bis 1.0.
  ///
  /// Derselbe Weg bringt auch Plätze: [command] `course` statt `begin`
  /// (siehe [sendCourse]).
  Future<void> run(
    TrackerLink link,
    Uint8List firmware, {
    void Function(double progress)? onProgress,
    String command = 'begin',
  }) async {
    var acked = 0;
    int? resendFrom;
    final answers = <String>[];
    Completer<void>? wake;

    void signal() {
      final w = wake;
      wake = null;
      if (w != null && !w.isCompleted) w.complete();
    }

    // Wartet auf irgendeine Meldung; true = Zeit abgelaufen.
    Future<bool> waitForMessage(Duration timeout) async {
      final w = wake ??= Completer<void>();
      try {
        await w.future.timeout(timeout);
        return false;
      } on TimeoutException {
        if (identical(wake, w)) wake = null;
        return true;
      }
    }

    Future<String> nextAnswer() async {
      final deadline = DateTime.now().add(answerTimeout);
      while (answers.isEmpty) {
        final left = deadline.difference(DateTime.now());
        if (left <= Duration.zero || await waitForMessage(left)) {
          throw TrackerUpdateException('Tracker antwortet nicht');
        }
      }
      return answers.removeAt(0);
    }

    final subscription = link.controlMessages.listen((text) {
      if (text.startsWith('ack ')) {
        acked = max(acked, int.tryParse(text.substring(4)) ?? acked);
      } else if (text.startsWith('resend ')) {
        resendFrom = int.tryParse(text.substring(7));
      } else {
        answers.add(text);
      }
      signal();
    });

    try {
      await link.preferFastConnection();
      await link.writeControl('$command ${firmware.length}');
      final ready = await nextAnswer();
      if (ready != 'ready') throw TrackerUpdateException(ready);

      final chunk = min(link.maxWriteLength, 512) - 4;
      var offset = 0;
      var stalls = 0;
      onProgress?.call(0);
      while (acked < firmware.length) {
        if (answers.isNotEmpty) throw TrackerUpdateException(answers.first);
        if (resendFrom case final from?) {
          resendFrom = null;
          offset = from;
          acked = max(acked, from);
        }
        if (offset - acked > window || offset >= firmware.length) {
          final before = acked;
          if (await waitForMessage(silence)) {
            offset = acked; // nichts gehört: ab letzter Quittung nochmals
          }
          stalls = acked == before ? stalls + 1 : 0;
          if (stalls > stallLimit) {
            throw TrackerUpdateException('Übertragung hängt');
          }
          continue;
        }
        final end = min(offset + chunk, firmware.length);
        final packet = Uint8List(4 + end - offset);
        ByteData.sublistView(packet).setUint32(0, offset, Endian.little);
        packet.setRange(4, packet.length, firmware, offset);
        await link.writeData(packet);
        offset = end;
        onProgress?.call(min(offset, firmware.length) / firmware.length);
      }

      await link.writeControl('end');
      final result = await nextAnswer();
      if (result != 'ok') throw TrackerUpdateException(result);
      onProgress?.call(1);
    } finally {
      // Nicht abwarten: Abmelden ist sofort wirksam, und das Warten darauf
      // hängt in Widget-Tests (simulierte Zeit) für immer.
      unawaited(subscription.cancel());
    }
  }
}

/// Schickt einen Platz (JSON von `trackerCourseJson`) an den Tracker. Der
/// prüft ihn, speichert ihn auf der SD-Karte und zeigt ihn an.
Future<void> sendCourse(
  TrackerLink link,
  String courseJson, {
  void Function(double progress)? onProgress,
  FirmwareUpdater? transfer,
}) => (transfer ?? FirmwareUpdater()).run(
  link,
  Uint8List.fromList(utf8.encode(courseJson)),
  onProgress: onProgress,
  command: 'course',
);

/// Holt fertige Runden vom Tracker (Gegenstück: send_round_list und
/// send_round_part in tracker_ble.c). Frage und Antwort über den
/// Steuer-Kanal, Stück für Stück, damit nie zu viel auf einmal unterwegs ist:
///
/// - `rounds` → `rounds R0001 R0002` (noch nicht übertragene)
/// - `get R0001 <Offset>` → `part R0001 <Offset> <Gesamt> <Text>`
/// - `sent R0001` → `sent R0001` (der Tracker benennt sie in S0001.TXT um)
class TrackerRounds {
  TrackerRounds(this.link, {this.timeout = const Duration(seconds: 5)});

  final TrackerLink link;
  final Duration timeout;

  Future<List<String>> list() async {
    final answer = await _ask(
      'rounds',
      (t) => t == 'rounds' || t.startsWith('rounds '),
    );
    return answer.split(' ').skip(1).where((n) => n.isNotEmpty).toList();
  }

  /// Ganzer Text einer Runden-Datei.
  Future<String> fetch(String name) async {
    final text = StringBuffer();
    var offset = 0;
    while (true) {
      final prefix = 'part $name $offset ';
      final answer = await _ask(
        'get $name $offset',
        (t) => t.startsWith(prefix) || t == 'error get',
      );
      if (answer == 'error get') {
        throw TrackerUpdateException('Runde $name nicht lesbar');
      }
      // Nach dem Präfix: "<Gesamt> <Text>" (der Text darf Leerzeichen haben)
      final rest = answer.substring(prefix.length);
      final space = rest.indexOf(' ');
      final total = int.parse(space < 0 ? rest : rest.substring(0, space));
      final part = space < 0 ? '' : rest.substring(space + 1);
      text.write(part);
      offset += part.length;
      if (offset >= total) return text.toString();
      if (part.isEmpty) {
        throw TrackerUpdateException('Runde $name unvollständig');
      }
    }
  }

  Future<void> markSent(String name) async {
    final answer = await _ask(
      'sent $name',
      (t) => t == 'sent $name' || t.startsWith('error sent'),
    );
    if (answer != 'sent $name') throw TrackerUpdateException(answer);
  }

  /// Schickt [command] und wartet auf die erste passende Antwort.
  Future<String> _ask(String command, bool Function(String) matches) async {
    final answer = link.controlMessages.firstWhere(matches).timeout(timeout);
    await link.writeControl(command);
    try {
      return await answer;
    } on TimeoutException {
      throw TrackerUpdateException('Tracker antwortet nicht');
    }
  }
}
