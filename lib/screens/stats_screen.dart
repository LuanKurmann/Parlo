import 'package:flutter/material.dart';

import '../models/round.dart';
import '../models/round_stats.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/trend_chart.dart';

/// Tab "Statistik": Ergebnis-Verlauf und Durchschnitte über alle Runden.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.rounds, required this.today});

  final List<Round> rounds;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final stats = RoundStats.from(rounds);

    return SafeArea(
      bottom: false,
      child: ListView(
        // Unten Platz für die schwebende Tab-Leiste.
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Text('Statistik', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 14),
          if (rounds.isEmpty)
            const _Hint(
              'Noch keine Zahlen. Beende deine erste Runde, '
              'dann rechne ich für dich mit.',
            )
          else ...[
            _TrendCard(trend: stats.trend, today: today),
            const SizedBox(height: 14),
            Row(
              children: [
                _Figure(
                  label: 'Fairways',
                  value: stats.fairwayPercent == null
                      ? '–'
                      : '${stats.fairwayPercent} %',
                ),
                const SizedBox(width: 10),
                _Figure(
                  label: 'Putts / Loch',
                  value: _oneDecimal(stats.puttsPerHole),
                ),
                const SizedBox(width: 10),
                _Figure(
                  label: 'Strafen / Rd.',
                  value: _oneDecimal(stats.penaltiesPerRound),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Eine Nachkommastelle mit Punkt, wie im Prototyp: "1.8".
  static String _oneDecimal(double? value) =>
      value == null ? '–' : value.toStringAsFixed(1);
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.trend, required this.today});

  final List<Round> trend;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final first = trend.first;
    final last = trend.last;
    final best = trend.map((r) => r.toPar).reduce((a, b) => a < b ? a : b);

    String label(Round r) =>
        '${formatRoundDate(r.date, now: today)} ${formatToPar(r.toPar)}';

    return AppCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ergebnis-Verlauf',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                'Bestes ${formatToPar(best)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Schläge zum Par, letzte ${trend.length} '
            '${trend.length == 1 ? 'Runde' : 'Runden'}',
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          if (trend.length < 2)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Ab zwei Runden siehst du hier deinen Verlauf.',
                style: TextStyle(fontSize: 15, color: AppColors.textMuted),
              ),
            )
          else ...[
            // Für Screenreader: das Diagramm als Satz beschreiben.
            Semantics(
              container: true,
              label:
                  'Verlauf von ${formatToPar(first.toPar)} '
                  'auf ${formatToPar(last.toPar)} zum Par',
              excludeSemantics: true,
              child: TrendChart(values: [for (final r in trend) r.toPar]),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label(first), style: _axisStyle),
                Text(label(last), style: _axisStyle),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static const _axisStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textMuted,
  );
}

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
            // FittedBox verkleinert den Text, falls die Kachel zu schmal ist.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label.toUpperCase(),
                style: AppTheme.overline.copyWith(fontSize: 11),
              ),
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

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, color: AppColors.textMuted),
      ),
    );
  }
}
