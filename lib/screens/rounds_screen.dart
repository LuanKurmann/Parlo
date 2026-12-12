import 'package:flutter/material.dart';

import '../models/round.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/pfiff.dart';
import '../widgets/round_tile.dart';

/// Bildschirm "Meine Runden": alle gespielten Runden, neueste zuerst.
class RoundsScreen extends StatelessWidget {
  const RoundsScreen({
    super.key,
    required this.rounds,
    required this.today,
    required this.onOpenRound,
  });

  final List<Round> rounds;
  final DateTime today;
  final ValueChanged<Round> onOpenRound;

  @override
  Widget build(BuildContext context) {
    final count = rounds.length == 1 ? '1 Runde' : '${rounds.length} Runden';

    return Scaffold(
      body: SafeArea(
        // ListView.builder baut nur die Zeilen, die gerade sichtbar sind.
        // Bei 200 Runden werden also nicht 200 Zeilen auf einmal erzeugt.
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          // +1 für den Kopfbereich oben.
          itemCount: rounds.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) return _Header(count: count, empty: rounds.isEmpty);
            final round = rounds[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RoundTile(
                round: round,
                today: today,
                onTap: () => onOpenRound(round),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count, required this.empty});

  final String count;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleBackButton(),
            const SizedBox(width: 12),
            Text(
              'Meine Runden',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (empty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Column(
              children: [
                Pfiff(mood: PfiffMood.sleep, size: 110),
                SizedBox(height: 8),
                Text(
                  'Noch keine Runden',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text(
                  'Sobald du eine Runde beendest, erscheint sie hier.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else ...[
          Text(count.toUpperCase(), style: AppTheme.overline),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
