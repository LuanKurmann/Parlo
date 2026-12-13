import 'package:flutter/material.dart';

import '../models/hole_score.dart';
import '../theme/app_colors.dart';

/// Fragt nach, wenn man ein Loch verlässt, auf dem der Ball laut Karte noch
/// nicht auf dem Grün liegt: Wie viele Schläge noch bis ins Loch? Oder
/// aufgehoben?
///
/// Gibt das fertige Loch zurück, oder null = abgebrochen (zurück zum Loch).
Future<HoleScore?> showHoleOutSheet(BuildContext context, HoleScore hole) =>
    showModalBottomSheet<HoleScore>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => HoleOutSheet(hole: hole),
    );

class HoleOutSheet extends StatefulWidget {
  const HoleOutSheet({super.key, required this.hole});

  final HoleScore hole;

  @override
  State<HoleOutSheet> createState() => _HoleOutSheetState();
}

class _HoleOutSheetState extends State<HoleOutSheet> {
  // Vorschlag: ein Schlag aufs Grün, dann zwei Putts.
  int _toGreen = 1;
  int _putts = 2;

  HoleScore get _result =>
      widget.hole.holeOut(toGreen: _toGreen, newPutts: _putts);

  /// Nicht über das Maximum: dann bleibt "+" wirkungslos.
  bool get _canAdd => _result.strokes < HoleScore.maxStrokes;

  @override
  Widget build(BuildContext context) {
    final total = _result.strokes;
    // SingleChildScrollView: Bei grosser Schrift oder kleinem Bildschirm
    // passt das Blatt sonst nicht und Flutter meldet einen Überlauf.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ball noch nicht im Loch',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Laut Karte liegt der Ball noch nicht auf dem Grün. Wie ging es '
            'weiter?',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          _Counter(
            label: 'Schläge bis aufs Grün',
            value: _toGreen,
            onMinus: _toGreen > 0 ? () => setState(() => _toGreen--) : null,
            onPlus: _canAdd ? () => setState(() => _toGreen++) : null,
          ),
          const SizedBox(height: 8),
          _Counter(
            label: 'Putts',
            value: _putts,
            onMinus: _putts > 0 ? () => setState(() => _putts--) : null,
            onPlus: _canAdd ? () => setState(() => _putts++) : null,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context, _result),
            child: Text('Loch mit $total Schlägen beenden'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, widget.hole.pickUp()),
            child: const Text('Aufgehoben'),
          ),
          const SizedBox(height: 4),
          const Text(
            'Aufgehoben zählt im Total als Doppelbogey, bringt aber keine XP '
            'und zählt nicht für Statistik und Abzeichen.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Zurück zum Loch'),
          ),
        ],
      ),
    );
  }
}

/// Zeile mit Beschriftung, "−", Zahl und "+". IconButtons bringen Tooltip
/// und Screenreader-Aktion von selbst mit.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final int value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          onPressed: onMinus,
          tooltip: '$label weniger',
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton.filledTonal(
          onPressed: onPlus,
          tooltip: '$label mehr',
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
