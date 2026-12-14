import 'package:flutter/material.dart';

import '../models/round.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import 'app_card.dart';

/// Eine gespielte Runde als Zeile: Schläge, Platz, Datum, Ergebnis zum Par.
/// Wird auf der Home-Seite und in "Meine Runden" verwendet.
class RoundTile extends StatelessWidget {
  const RoundTile({
    super.key,
    required this.round,
    required this.today,
    required this.onTap,
  });

  final Round round;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = formatRoundDate(round.date, now: today);

    return AppCard(
      radius: 20,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.greenTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${round.totalStrokes}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        round.courseName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$date · ${round.holes.length} Loch'
                        '${round.fromTracker ? ' · Tracker' : ''}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatToPar(round.toPar),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  '›',
                  style: TextStyle(fontSize: 20, color: AppColors.textSubtle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
