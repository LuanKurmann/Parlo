import 'package:flutter/material.dart';

import '../models/round.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/pfiff.dart';
import '../widgets/round_tile.dart';

/// Startseite (Tab "Home").
///
/// Die Home-Seite weiss nicht, wie man eine Runde startet oder Tabs wechselt.
/// Sie bekommt dafür Funktionen von aussen (Callbacks). So bleibt sie
/// einfach und lässt sich gut testen.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.today,
    this.name = '',
    required this.pausedRound,
    required this.pausedHole,
    required this.lastRound,
    required this.onStartRound,
    required this.onResumeRound,
    required this.onOpenStats,
    required this.onOpenBadges,
    required this.onOpenRounds,
    required this.onOpenRound,
  });

  final DateTime today;

  /// Vorname für die Begrüssung; leer = nur "Hoi.".
  final String name;

  /// Pausierte Runde (null = keine) und ihr aktuelles Loch (ab 0).
  final Round? pausedRound;
  final int pausedHole;

  /// Zuletzt gespielte Runde (null = noch keine).
  final Round? lastRound;

  final VoidCallback onStartRound;
  final VoidCallback onResumeRound;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenBadges;
  final VoidCallback onOpenRounds;
  final ValueChanged<Round> onOpenRound;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final paused = pausedRound;

    // Was die grüne Karte sagt, hängt vom Zustand ab.
    final (message, buttonLabel, onHeroTap, mood) = switch ((
      paused,
      lastRound,
    )) {
      (final Round p, _) => (
        'Deine Runde läuft noch: Loch ${pausedHole + 1} von ${p.holes.length}.',
        'Runde fortsetzen',
        onResumeRound,
        PfiffMood.happy,
      ),
      (null, null) => (
        'Noch keine Runde gespielt. Starten wir die erste?',
        'Runde starten',
        onStartRound,
        PfiffMood.sleep,
      ),
      _ => (
        'Schön, dass du da bist. Bereit für eine Runde?',
        'Runde starten',
        onStartRound,
        PfiffMood.wave,
      ),
    };

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          Text(formatDateLong(today).toUpperCase(), style: AppTheme.overline),
          const SizedBox(height: 6),
          Text(
            name.isEmpty ? 'Hoi.' : 'Hoi $name.',
            style: text.headlineLarge,
            // Sehr lange Vornamen nicht über den halben Bildschirm.
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          _HeroCard(
            mood: mood,
            message: message,
            buttonLabel: buttonLabel,
            onTap: onHeroTap,
          ),
          const SizedBox(height: 14),
          // IntrinsicHeight + stretch: Alle Kacheln werden so hoch wie die
          // höchste (z. B. wenn "Neue Runde" auf zwei Zeilen umbricht).
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _QuickTile(
                  icon: Icons.flag_rounded,
                  iconBackground: AppColors.greenTint,
                  label: 'Neue Runde',
                  onTap: onStartRound,
                ),
                const SizedBox(width: 10),
                _QuickTile(
                  icon: Icons.bar_chart_rounded,
                  iconBackground: AppColors.amberTint,
                  label: 'Statistik',
                  onTap: onOpenStats,
                ),
                const SizedBox(width: 10),
                _QuickTile(
                  icon: Icons.emoji_events_rounded,
                  iconBackground: AppColors.blueTint,
                  label: 'Abzeichen',
                  onTap: onOpenBadges,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Letzte Runde',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: onOpenRounds,
                child: const Text('Alle Runden ›'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (lastRound case final round?)
            RoundTile(
              round: round,
              today: today,
              onTap: () => onOpenRound(round),
            )
          else
            const _NoRoundsYet(),
        ],
      ),
    );
  }
}

/// Die grosse grüne Karte mit Begrüssung und "Runde starten".
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.mood,
    required this.message,
    required this.buttonLabel,
    required this.onTap,
  });

  final PfiffMood mood;
  final String message;
  final String buttonLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      // clipBehavior schneidet den Deko-Kreis an den runden Ecken ab.
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.greenLight, AppColors.greenDark],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xBF0B5D2E),
            offset: Offset(0, 24),
            blurRadius: 40,
            spreadRadius: -22,
          ),
        ],
      ),
      // Stack legt Widgets übereinander: hinten der Kreis, vorne der Inhalt.
      child: Stack(
        children: [
          Positioned(
            right: -70,
            bottom: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x1AFFFFFF),
              ),
            ),
          ),
          Positioned(right: 6, bottom: 4, child: Pfiff(mood: mood, size: 104)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Rechts Platz für Pfiff lassen.
                Padding(
                  padding: const EdgeInsets.only(right: 104),
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.greenDark,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text('$buttonLabel  →'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kachel mit Icon und Text für den Schnellzugriff.
class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.iconBackground,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: EdgeInsets.zero,
        radius: 26,
        // Material + InkWell: macht die Karte antippbar, mit Tipp-Effekt.
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(26),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 22, color: AppColors.text),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hinweis, solange noch keine Runde gespielt wurde.
class _NoRoundsYet extends StatelessWidget {
  const _NoRoundsYet();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        // Im Prototyp gestrichelt. Flutter kann das nicht von Haus aus,
        // deshalb vorerst eine durchgezogene Linie.
        border: Border.all(color: AppColors.borderMuted, width: 2),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Text(
        'Noch keine Runden. Starte deine erste, ich zähle mit.',
        style: TextStyle(
          fontSize: 15,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
