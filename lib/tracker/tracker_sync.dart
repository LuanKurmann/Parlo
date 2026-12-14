import 'dart:async';

import '../models/club.dart';
import '../models/round.dart';
import 'ble_tracker.dart';
import 'tracker_protocol.dart';
import 'tracker_round.dart';

/// Holt fertige Runden automatisch vom Tracker, solange die App offen ist
/// (nur Debug-Versionen, siehe AppShell): kurz suchen, verbinden, neue
/// Runden abholen, speichern lassen, beim Tracker als übertragen melden,
/// wieder trennen. Der Tracker bleibt so die meiste Zeit frei.
class TrackerRoundSync {
  TrackerRoundSync({
    required this.bluetooth,
    required this.save,
    this.prepareRound,
    this.clubFor,
    this.searchTime = const Duration(seconds: 6),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TrackerBluetooth bluetooth;

  /// Speichert eine übernommene Runde. Erst danach meldet die App dem
  /// Tracker "übertragen": Geht etwas schief, bleibt sie dort liegen.
  final Future<void> Function(Round round) save;

  /// Ergänzt die Runde mit Daten der App (richtiger Name, Längen).
  final Future<Round> Function(Round round)? prepareRound;

  /// Schläger zu einem Schlüssel (Bag der App, eigene Schläger).
  final Club Function(String key)? clubFor;

  final Duration searchTime;
  final DateTime Function() _clock;

  bool _running = false;

  /// Solange der Tracker-Bildschirm offen ist, wird nichts gemacht: Der
  /// Tracker nimmt nur eine Verbindung an.
  static bool paused = false;

  /// Ein Durchgang. Gibt die übernommenen Runden zurück (leer, wenn kein
  /// Tracker in der Nähe war oder er nichts Neues hatte).
  Future<List<Round>> runOnce() async {
    if (_running || paused) return const [];
    _running = true;
    TrackerLink? link;
    try {
      // Nie selbst nach der Erlaubnis fragen: Das macht der
      // Tracker-Bildschirm beim ersten Verbinden.
      if (!await bluetooth.isReady()) return const [];
      final tracker = await _find();
      if (tracker == null || paused) return const [];
      link = await bluetooth.connect(tracker);
      final rounds = TrackerRounds(link);
      final imported = <Round>[];
      for (final name in await rounds.list()) {
        final text = await rounds.fetch(name);
        var round = roundFromTracker(text, now: _clock(), clubFor: clubFor);
        if (round != null) {
          round = await prepareRound?.call(round) ?? round;
          await save(round);
          imported.add(round);
        }
        // Auch leere Runden als übertragen melden, sonst kämen sie immer
        // wieder
        await rounds.markSent(name);
      }
      return imported;
    } catch (_) {
      // Verbindung abgerissen o. Ä.: beim nächsten Mal wieder versuchen
      return const [];
    } finally {
      await link?.disconnect();
      _running = false;
    }
  }

  Future<TrackerSighting?> _find() async {
    try {
      return await bluetooth.scan().first.timeout(searchTime);
    } on TimeoutException {
      return null;
    } on StateError {
      return null; // Suche ohne Treffer beendet
    }
  }
}
