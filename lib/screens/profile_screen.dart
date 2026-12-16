import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../models/progress.dart';
import '../models/round.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/badge_medal.dart';
import '../widgets/pfiff.dart';
import '../widgets/speech_bubble.dart';

/// Tab "Profil": Level mit XP, Link zu den Runden und die Abzeichen.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.rounds,
    required this.onOpenRounds,
    required this.onOpenSettings,
    this.onOpenBag,
    this.bagCount = 0,
  });

  final Profile profile;
  final List<Round> rounds;
  final VoidCallback onOpenRounds;
  final VoidCallback onOpenSettings;

  /// "Mein Bag" öffnen. null = Zeile ausblenden.
  final VoidCallback? onOpenBag;
  final int bagCount;

  @override
  Widget build(BuildContext context) {
    final progress = Progress.from(rounds);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              const Pfiff(size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name.isEmpty ? 'Profil' : profile.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${profile.handicapText} · ${rounds.length} '
                      '${rounds.length == 1 ? 'Runde' : 'Runden'}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onOpenSettings,
                tooltip: 'Einstellungen',
                icon: const Icon(Icons.settings_rounded),
                color: AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _LevelCard(progress: progress),
          const SizedBox(height: 12),
          _LinkTile(
            title: 'Meine Runden',
            subtitle: '${rounds.length} erfasst',
            onTap: onOpenRounds,
          ),
          if (onOpenBag case final openBag?) ...[
            const SizedBox(height: 10),
            _LinkTile(
              title: 'Mein Bag',
              subtitle: '$bagCount Schläger',
              onTap: openBag,
            ),
          ],
          const SizedBox(height: 22),
          Text(
            'Abzeichen · ${progress.earnedBadges} von '
            '${progress.badges.length}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            // Feste Zellhöhe statt Seitenverhältnis: Kreis (72) + Abstand
            // + Platz für zwei Zeilen Text. Mit einem Seitenverhältnis
            // würden die Zellen auf breiten Geräten unnötig hoch.
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisExtent: 120,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            children: [
              for (final badge in progress.badges)
                _BadgeButton(
                  badge: badge,
                  onTap: () => _showBadge(context, badge),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBadge(BuildContext context, Achievement badge) {
    // Ein Bottom Sheet fährt von unten herein und schliesst sich
    // beim Tippen daneben oder beim Wischen nach unten.
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _BadgeSheet(badge: badge),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.progress});

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.greenLight, AppColors.greenDark],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Level ${progress.level}',
                  style: white.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${progress.xp} XP gesamt',
                style: white.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _Bar(
            fraction: progress.xpInLevel / Progress.xpPerLevel,
            color: AppColors.lime,
            background: Colors.white.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 10),
          Text(
            'Noch ${progress.xpToNextLevel} XP bis Level ${progress.level + 1}',
            style: white.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Fortschrittsbalken mit runden Enden.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.fraction,
    required this.color,
    required this.background,
  });

  final double fraction;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 10,
        color: color,
        backgroundColor: background,
        borderRadius: BorderRadius.circular(5),
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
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

class _BadgeButton extends StatelessWidget {
  const _BadgeButton({required this.badge, required this.onTap});

  final Achievement badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: '${badge.name}, ${badge.earned ? 'verdient' : 'noch gesperrt'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            BadgeMedal(badge: badge),
            const SizedBox(height: 8),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: badge.earned ? AppColors.text : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeSheet extends StatelessWidget {
  const _BadgeSheet({required this.badge});

  final Achievement badge;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          // min: Das Sheet ist nur so hoch wie sein Inhalt.
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Pfiff(
                  mood: badge.earned ? PfiffMood.cheer : PfiffMood.think,
                  size: 64,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SpeechBubble(
                    text: badge.earned
                        ? 'Freigeschaltet. Stark gespielt!'
                        : 'Noch gesperrt. Das schaffst du.',
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  container: true,
                  button: true,
                  label: 'Schliessen',
                  excludeSemantics: true,
                  child: IconButton.filled(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceMuted,
                      foregroundColor: AppColors.text,
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                BadgeMedal(badge: badge),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        badge.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        badge.description,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Bar(
              fraction: badge.fraction,
              color: AppColors.green,
              background: AppColors.surfaceMuted,
            ),
            const SizedBox(height: 10),
            Text(
              badge.progressText,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
