import 'dart:convert';

import 'package:flutter/services.dart';

/// Die Tracker-Firmware, die mit der App kommt (assets/tracker/, erzeugt
/// mit hardware/tracker/tools/copy_to_app.sh).
class BundledFirmware {
  const BundledFirmware({required this.version, required this.bytes});

  final String version;
  final Uint8List bytes;

  static Future<BundledFirmware> load([AssetBundle? bundle]) async {
    final assets = bundle ?? rootBundle;
    final info = jsonDecode(
      await assets.loadString('assets/tracker/firmware.json'),
    ) as Map<String, dynamic>;
    final data = await assets.load('assets/tracker/parlo_tracker.bin');
    return BundledFirmware(
      version: info['version'] as String,
      bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }
}
