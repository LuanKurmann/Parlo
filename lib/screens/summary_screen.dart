import 'package:flutter/material.dart';

import '../models/progress.dart';
import '../models/round.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/badge_medal.dart';
import '../widgets/pfiff.dart';

/// Bildschirm "Zusammenfassung" nach dem letzten Loch.
///
/// StatelessWidget: Hier ändert sich nichts mehr, es wird nur angezeigt.
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({
    super.key,
    required this.round,
    required this.reward,
    required this.onDone,
  });

  final Round round;
  final RoundReward reward;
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
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Expanded + Scrollen: Der Inhalt darf länger werden als der
              // Bildschirm (z. B. mit mehreren neuen Abzeichen), der Button
              // bleibt trotzdem unten.
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: Pfiff(mood: PfiffMood.cheer, size: 140),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Runde geschafft!',
                        textAlign: TextAlign.center,
                        style: text.headlineMedium?.copyWith(fontSize: 32),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        [
                          round.courseName,
                          if (round.tee != null) 'Abschlag ${round.tee}',
                          '${formatToPar(round.toPar)} zum Par',
                        ].join(' · '),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          _StatTile(
                            value: '${round.totalStrokes}',
                            label: 'Schläge',
                          ),
                          const SizedBox(width: 8),
                          _StatTile(
                            value: '${round.totalPutts}',
                            label: 'Putts',
                          ),
                          const SizedBox(width: 8),
                          _StatTile(value: fairways, label: 'Fairways'),
                          const SizedBox(width: 8),
                          _StatTile(
                            value: '${round.penaltyStrokes}',
                            label: 'Strafen',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _XpCard(reward: reward),
                      for (final badge in reward.newBadges) ...[
                        const SizedBox(height: 10),
                        _NewBadge(badge: badge),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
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

/// Hellgrüne Karte: "+180 XP" zählt hoch, der Balken füllt sich.
class _XpCard extends StatelessWidget {
  const _XpCard({required this.reward});

  final RoundReward reward;

  @override
  Widget build(BuildContext context) {
    final after = reward.after;
    final endFraction = after.xpInLevel / Progress.xpPerLevel;
    // Bei Level-Up startet der Balken im neuen Level bei 0,
    // sonst dort, wo er vor der Runde stand.
    final startFraction = reward.levelUp
        ? 0.0
        : reward.before.xpInLevel / Progress.xpPerLevel;

    // Ist "Bewegung reduzieren" in den iPhone-Einstellungen an,
    // zeigen wir sofort das Endergebnis ohne Animation.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // TweenAnimationBuilder animiert einen Wert von begin nach end
    // und ruft builder bei jedem Bild (Frame) mit dem aktuellen Wert auf.
    // t läuft hier von 0.0 bis 1.0.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        final shownXp = (reward.xp * t).round();
        final fraction = startFraction + (endFraction - startFraction) * t;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.limeTint,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '+$shownXp XP',
                style: const TextStyle(
                  fontSize: 40,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.limeText,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 14,
                  color: AppColors.lime,
                  backgroundColor: Colors.white,
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                reward.levelUp
                    ? 'Level ${after.level} erreicht!'
                    : 'Level ${after.level}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.limeText,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Weisse Karte "Neues Abzeichen" mit dem Abzeichen.
class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.badge});

  final Achievement badge;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          BadgeMedal(badge: badge, size: 48),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Neues Abzeichen',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
              Text(
                badge.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
