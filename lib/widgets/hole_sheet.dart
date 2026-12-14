import 'package:flutter/material.dart';

import '../models/hole_score.dart';
import '../models/settings.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';

/// Öffnet den Loch-Verlauf als Blatt von unten.
Future<void> showHoleSheet(
  BuildContext context,
  HoleScore hole, {
  DistanceUnit unit = DistanceUnit.meters,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  // Darf höher als die halbe Bildschirmhöhe werden (viele Schläge).
  isScrollControlled: true,
  builder: (context) => HoleSheet(hole: hole, unit: unit),
);

/// Loch-Verlauf: Ergebnis, einzelne Schläge mit Schläger und Distanz,
/// Putts und Strafschläge.
class HoleSheet extends StatelessWidget {
  const HoleSheet({super.key, required this.hole, required this.unit});

  final HoleScore hole;
  final DistanceUnit unit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [HoleHistory(hole: hole, unit: unit)],
        ),
      ),
    );
  }
}

/// Inhalt des Loch-Verlaufs (ohne Rollen): Titel, Ergebnis und die
/// Schläge. Steht im Blatt und im Rückblick auf eine Runde.
class HoleHistory extends StatelessWidget {
  const HoleHistory({
    super.key,
    required this.hole,
    required this.unit,
    this.showTitle = true,
  });

  final HoleScore hole;
  final DistanceUnit unit;

  /// false, wenn der Bildschirm das Loch schon im Kopf zeigt.
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final summary = [
      '${hole.strokes} ${hole.strokes == 1 ? 'Schlag' : 'Schläge'}',
      '${hole.putts} ${hole.putts == 1 ? 'Putt' : 'Putts'}',
      hole.inPlay ? 'Unterwegs' : hole.scoreName,
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle)
          Text(
            'Loch ${hole.number} · Par ${hole.par}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        const SizedBox(height: 4),
        Text(
          summary,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        if (hole.shots.isEmpty)
          const Text(
            'Keine Schläge auf der Karte erfasst.',
            style: TextStyle(color: AppColors.textMuted),
          )
        else
          for (final (i, shot) in hole.shots.indexed)
            if (shot.drop case final drop?)
              _Line(
                number: '${i + 1}',
                title: drop.label,
                detail: shot.back ? 'von der alten Stelle' : 'mit Drop',
                danger: true,
              )
            else
              _Line(
                number: '${i + 1}',
                title: shot.club?.label ?? 'Schlag',
                detail: [
                  formatDistance(shot.meters, unit),
                  if (shot.onGreen) 'aufs Grün',
                ].join(' · '),
              ),
        // Marke "P" statt einer Zahl: Die Zahlen links nummerieren die Schläge
        if (hole.putts > 0)
          _Line(
            number: 'P',
            title: '${hole.putts} ${hole.putts == 1 ? 'Putt' : 'Putts'}',
            detail: 'auf dem Grün',
          ),
        if (hole.penalties.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final p in hole.penalties)
            _Line(
              number: '+${p.strokes}',
              title: p.label,
              detail: 'Strafschlag',
              danger: true,
            ),
        ],
      ],
    );
  }
}

/// Eine Zeile: runde Marke links, Titel und Detail.
class _Line extends StatelessWidget {
  const _Line({
    required this.number,
    required this.title,
    required this.detail,
    this.danger = false,
  });

  final String number;
  final String title;
  final String detail;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: danger
                ? AppColors.dangerTint
                : AppColors.greenTint,
            child: Text(
              number,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: danger ? AppColors.danger : AppColors.greenDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            detail,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
