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
    final summary = [
      '${hole.strokes} ${hole.strokes == 1 ? 'Schlag' : 'Schläge'}',
      '${hole.putts} ${hole.putts == 1 ? 'Putt' : 'Putts'}',
      hole.inPlay ? 'Unterwegs' : hole.scoreName,
    ].join(' · ');

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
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
                    number: 'D',
                    title: 'Drop · ${drop.label}',
                    detail: shot.back ? 'Alte Stelle' : 'Neue Stelle',
                    danger: true,
                  )
                else
                  _Line(
                    // Drops nicht mitzählen: Schlag 3 bleibt Schlag 3.
                    number: '${_played(hole, i) + 1}',
                    title: shot.club?.label ?? 'Schlag',
                    detail: [
                      formatDistance(shot.meters, unit),
                      if (shot.onGreen) 'aufs Grün',
                    ].join(' · '),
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
        ),
      ),
    );
  }
}

/// Gespielte Schläge vor Eintrag [index] (ohne Drops).
int _played(HoleScore hole, int index) =>
    hole.shots.take(index).where((s) => !s.isDrop).length;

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
