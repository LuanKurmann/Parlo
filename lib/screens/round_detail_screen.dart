import 'package:flutter/material.dart';

import '../models/round.dart';
import '../models/settings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/hole_sheet.dart';
import '../widgets/score_cell.dart';

/// Bildschirm "Runden-Detail": Ergebnis, Kennzahlen und Scorekarte.
class RoundDetailScreen extends StatelessWidget {
  const RoundDetailScreen({
    super.key,
    required this.round,
    required this.today,
    this.distanceUnit = DistanceUnit.meters,
    this.onOpenHole,
  });

  final Round round;
  final DateTime today;

  /// Für die Distanzen im Loch-Verlauf.
  final DistanceUnit distanceUnit;

  /// Loch antippen: Rückblick mit Karte (Index des Lochs). null = nur der
  /// Verlauf als Blatt von unten.
  final ValueChanged<int>? onOpenHole;

  @override
  Widget build(BuildContext context) {
    final date = formatRoundDate(round.date, now: today);
    final fairways = round.fairwayHoles == 0
        ? '–'
        : '${round.fairwaysHit}/${round.fairwayHoles}';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                const CircleBackButton(),
                const SizedBox(width: 12),
                Text('RUNDE', style: AppTheme.overline),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              round.courseName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              '$date · ${round.holes.length} Loch'
              '${round.fromTracker ? ' · vom Tracker' : ''}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            _ResultCard(round: round),
            const SizedBox(height: 14),
            Row(
              children: [
                _Figure(label: 'Putts', value: '${round.totalPutts}'),
                const SizedBox(width: 10),
                _Figure(label: 'Fairways', value: fairways),
                const SizedBox(width: 10),
                _Figure(label: 'Strafen', value: '${round.penaltyStrokes}'),
              ],
            ),
            const SizedBox(height: 20),
            Text('LOCH FÜR LOCH', style: AppTheme.overline),
            const SizedBox(height: 4),
            const Text(
              'Tippe auf ein Loch für Karte und Spielverlauf.',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            // Raster mit 6 Spalten. shrinkWrap + NeverScrollable: Das Raster
            // ist so hoch wie sein Inhalt und scrollt nicht selbst, sondern
            // zusammen mit der ganzen Seite (ListView aussen).
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisExtent: 56,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
              ),
              itemCount: round.holes.length,
              // Antippen öffnet Karte und Verlauf des Lochs.
              itemBuilder: (context, i) => ScoreCell(
                hole: round.holes[i],
                onTap: () => onOpenHole != null
                    ? onOpenHole!(i)
                    : showHoleSheet(
                        context,
                        round.holes[i],
                        unit: distanceUnit,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grüne Karte mit Gesamtschlägen und Ergebnis zum Par.
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.round});

  final Round round;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.greenLight, AppColors.greenDark],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ERGEBNIS',
                  style: AppTheme.overline.copyWith(color: Colors.white),
                ),
                Text(
                  '${round.totalStrokes}',
                  style: const TextStyle(
                    fontSize: 44,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.6,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${formatToPar(round.toPar)} zum Par',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kleine Kachel: Bezeichnung oben, Zahl darunter.
class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: AppTheme.overline.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
