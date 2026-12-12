import 'package:flutter/material.dart';

import '../models/round.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';

/// Bildschirm "Zusammenfassung" nach dem letzten Loch.
///
/// StatelessWidget: Hier ändert sich nichts mehr, es wird nur angezeigt.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key, required this.round, required this.onDone});

  final Round round;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fairways = round.fairwayHoles == 0
        ? '–'
        : '${round.fairwaysHit}/${round.fairwayHoles}';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Runde geschafft!',
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(fontSize: 32),
              ),
              const SizedBox(height: 8),
              Text(
                '${round.courseName} · ${formatToPar(round.toPar)} zum Par',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _StatTile(value: '${round.totalStrokes}', label: 'Schläge'),
                  const SizedBox(width: 8),
                  _StatTile(value: '${round.totalPutts}', label: 'Putts'),
                  const SizedBox(width: 8),
                  _StatTile(value: fairways, label: 'Fairways'),
                  const SizedBox(width: 8),
                  _StatTile(value: '${round.penaltyStrokes}', label: 'Strafen'),
                ],
              ),
              const Spacer(),
              FilledButton(onPressed: onDone, child: const Text('Fertig')),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kleine Kachel: grosse Zahl, darunter die Bezeichnung.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    // Expanded: Alle vier Kacheln teilen sich die Breite gleichmässig.
    return Expanded(
      child: AppCard(
        radius: 18,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            // FittedBox verkleinert die Zahl, falls sie nicht reinpasst
            // (z. B. "11/14" auf einem schmalen Handy).
            FittedBox(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
