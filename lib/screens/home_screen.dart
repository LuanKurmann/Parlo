import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';

/// Startseite (Tab "Home").
///
/// Die Home-Seite weiss nicht, wie man eine Runde startet oder Tabs wechselt.
/// Sie bekommt dafür Funktionen von aussen (Callbacks). So bleibt sie
/// einfach und lässt sich gut testen.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onStartRound,
    required this.onOpenStats,
    required this.onOpenBadges,
    this.today,
  });

  final VoidCallback onStartRound;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenBadges;

  /// Nur für Tests: festes Datum statt "heute".
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          Text(
            formatDateLong(today ?? DateTime.now()).toUpperCase(),
            style: _overlineStyle,
          ),
          const SizedBox(height: 6),
          Text('Hoi.', style: text.headlineLarge),
          const SizedBox(height: 14),
          _HeroCard(onStart: onStartRound),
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
        ],
      ),
    );
  }
}

const _overlineStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.1,
  color: AppColors.textSubtle,
);

/// Die grosse grüne Karte mit Begrüssung und "Runde starten".
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onStart});

  final VoidCallback onStart;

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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  width: 220,
                  child: Text(
                    'Schön, dass du da bist. Bereit für eine Runde?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onStart,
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
                  child: const Text('Runde starten  →'),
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
