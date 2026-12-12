import 'package:flutter/material.dart';

import '../models/settings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/segmented_choice.dart';

/// Bildschirm "Einstellungen", geöffnet über das Zahnrad im Profil.
///
/// Stateful, weil sich die Anzeige sofort ändern soll, wenn man umschaltet.
/// Gespeichert wird über [onChanged] beim Eltern-Widget (AppShell).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  final Settings settings;
  final ValueChanged<Settings> onChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Settings _settings = widget.settings;

  void _update(Settings settings) {
    setState(() => _settings = settings);
    widget.onChanged(settings);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                const CircleBackButton(),
                const SizedBox(width: 12),
                Text(
                  'Einstellungen',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text('RUNDE', style: AppTheme.overline),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: _SettingRow(
                label: 'Distanzen',
                child: SegmentedChoice(
                  options: const [
                    (DistanceUnit.meters, 'Meter'),
                    (DistanceUnit.yards, 'Yards'),
                  ],
                  selected: _settings.distanceUnit,
                  onChanged: (unit) =>
                      _update(_settings.copyWith(distanceUnit: unit)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eine Zeile: Beschriftung links, Bedienelement rechts.
class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          child,
        ],
      ),
    );
  }
}
