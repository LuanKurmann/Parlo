import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../models/profile.dart';
import '../models/settings.dart';
import '../legal/legal_texts.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import 'legal_screen.dart';
import 'tracker_screen.dart';
import '../tracker/tracker_course.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/hold_button.dart';
import '../widgets/segmented_choice.dart';

/// Bildschirm "Einstellungen", geöffnet über das Zahnrad im Profil.
///
/// Stateful, weil sich die Anzeige sofort ändern soll, wenn man umschaltet.
/// Gespeichert wird über [onChanged] beim Eltern-Widget (AppShell).
/// Versteckter Tracker-Bereich (ESP über Bluetooth), nur in Debug-Versionen:
/// 7× auf die Version tippen. Bleibt freigeschaltet, solange die App läuft.
bool trackerUnlocked = false;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.profile,
    required this.onProfileChanged,
    this.onReplayOnboarding,
    this.onDeleteAllData,
    this.trackerCourses,
  });

  final Settings settings;
  final ValueChanged<Settings> onChanged;
  final Profile profile;
  final ValueChanged<Profile> onProfileChanged;
  final VoidCallback? onReplayOnboarding;

  /// "Alle Daten löschen", nach der Rückfrage. null = kein Eintrag.
  final Future<void> Function()? onDeleteAllData;

  /// Plätze für den versteckten Tracker-Bereich (nur Debug-Versionen).
  final TrackerCourseSource? trackerCourses;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Settings _settings = widget.settings;
  late Profile _profile = widget.profile;

  /// Hält den Text im Namensfeld. Muss in dispose() freigegeben werden.
  late final _name = TextEditingController(text: widget.profile.name);

  /// Handicap, das "Noch kein Handicap" überlebt: Schaltet man es aus und
  /// wieder ein, ist der alte Wert noch da.
  late double _lastHandicap = widget.profile.handicap ?? 36.0;

  /// App-Version, nur in Debug-Versionen angezeigt.
  String? _version;
  int _versionTaps = 0;

  @override
  void initState() {
    super.initState();
    // kDebugMode ist eine Konstante: In der Store-Version (release) wirft
    // der Compiler alles weg, was nur bei true läuft.
    if (kDebugMode) {
      PackageInfo.fromPlatform().then(
        (info) {
          if (mounted) {
            setState(() => _version = '${info.version} (${info.buildNumber})');
          }
        },
        onError: (Object _) {}, // in Tests gibt es kein PackageInfo
      );
    }
  }

  void _tapVersion() {
    if (trackerUnlocked) return _openTracker();
    _versionTaps++;
    final left = 7 - _versionTaps;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (left <= 0) {
      setState(() => trackerUnlocked = true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Tracker freigeschaltet')),
      );
      _openTracker();
    } else if (_versionTaps >= 3) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Noch $left× tippen'),
          duration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  void _openTracker() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TrackerScreen(courses: widget.trackerCourses),
    ),
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _update(Settings settings) {
    setState(() => _settings = settings);
    widget.onChanged(settings);
  }

  void _updateProfile(Profile profile) {
    setState(() => _profile = profile);
    widget.onProfileChanged(profile);
  }

  // Der Name wird ohne Leerzeichen am Rand gespeichert. Das Feld selbst
  // behält den Text, sonst könnte man kein Leerzeichen tippen.
  void _setName(String text) =>
      _updateProfile(Profile(name: text.trim(), handicap: _profile.handicap));

  void _stepHandicap(int tenths) {
    _lastHandicap = Profile.stepHandicap(_lastHandicap, tenths);
    _updateProfile(Profile(name: _profile.name, handicap: _lastHandicap));
  }

  void _setNoHandicap(bool none) => _updateProfile(
    Profile(name: _profile.name, handicap: none ? null : _lastHandicap),
  );

  void _openLegal(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _confirmDeleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alle Daten löschen?'),
        content: const Text(
          'Profil, alle Runden, Bag, ergänzte und eigene Plätze sowie die '
          'Einstellungen werden von diesem Gerät gelöscht. Das lässt sich '
          'nicht rückgängig machen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Alles löschen'),
          ),
        ],
      ),
    );
    if (ok == true) await widget.onDeleteAllData?.call();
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
            const Text('PROFIL', style: AppTheme.overline),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
              child: Column(
                children: [
                  TextField(
                    controller: _name,
                    onChanged: _setName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'Name',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (_profile.handicap case final handicap?)
                    _SettingRow(
                      label: 'Handicap',
                      child: Row(
                        children: [
                          HoldButton(
                            symbol: '−',
                            semanticLabel: 'Handicap weniger',
                            size: 44,
                            onStep: (tenths) => _stepHandicap(-tenths),
                          ),
                          SizedBox(
                            width: 64,
                            child: Text(
                              handicap.toStringAsFixed(1),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          HoldButton(
                            symbol: '+',
                            semanticLabel: 'Handicap mehr',
                            size: 44,
                            onStep: _stepHandicap,
                          ),
                        ],
                      ),
                    ),
                  // Eigenes Material, damit der Tipp-Effekt auf der weissen
                  // Karte sichtbar ist.
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Noch kein Handicap',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      value: _profile.handicap == null,
                      onChanged: _setNoHandicap,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('RUNDE', style: AppTheme.overline),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Column(
                children: [
                  _SettingRow(
                    label: 'Start mit',
                    child: SegmentedChoice(
                      options: const [(false, 'Scorecard'), (true, 'Karte')],
                      selected: _settings.startWithMap,
                      onChanged: (map) =>
                          _update(_settings.copyWith(startWithMap: map)),
                    ),
                  ),
                  _SettingRow(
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
                  _SettingRow(
                    label: 'Löcher',
                    child: SegmentedChoice(
                      options: const [(true, '9'), (false, '18')],
                      selected: _settings.nineHoles,
                      onChanged: (nine) =>
                          _update(_settings.copyWith(nineHoles: nine)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('APP', style: AppTheme.overline),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Animationen',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: const Text(
                        'Bewegung von Pfiff und Übergängen',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      value: _settings.animations,
                      onChanged: (on) =>
                          _update(_settings.copyWith(animations: on)),
                    ),
                    if (widget.onReplayOnboarding case final replay?)
                      _LinkRow(
                        title: 'Einführung erneut ansehen',
                        onTap: replay,
                      ),
                    if (kDebugMode && trackerUnlocked)
                      _LinkRow(title: 'Tracker', onTap: _openTracker),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text('RECHTLICHES', style: AppTheme.overline),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    _LinkRow(
                      title: 'Datenschutz',
                      onTap: () => _openLegal(
                        const LegalScreen(
                          title: 'Datenschutz',
                          sections: privacySections,
                          footer: 'Stand: $privacyDate',
                        ),
                      ),
                    ),
                    _LinkRow(
                      title: 'Impressum',
                      onTap: () => _openLegal(
                        const LegalScreen(
                          title: 'Impressum',
                          sections: imprintSections,
                        ),
                      ),
                    ),
                    _LinkRow(
                      title: 'Lizenzen und Quellen',
                      // Fertige Seite von Flutter: alle Pakete, dazu Schrift,
                      // OpenStreetMap und swisstopo (siehe licenses.dart).
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'Parlo',
                        applicationLegalese:
                            'Platzdaten © OpenStreetMap-Mitwirkende (ODbL). '
                            'Luftbilder © swisstopo.',
                      ),
                    ),
                    if (widget.onDeleteAllData != null)
                      _LinkRow(
                        title: 'Alle Daten löschen',
                        color: AppColors.danger,
                        onTap: _confirmDeleteAll,
                      ),
                  ],
                ),
              ),
            ),
            if (kDebugMode && _version != null) ...[
              const SizedBox(height: 22),
              Center(
                child: GestureDetector(
                  onTap: _tapVersion,
                  // Auch auf den Rand um den Text tippen können
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      'Parlo $_version',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tippbare Zeile mit Pfeil, z. B. "Datenschutz".
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.onTap,
    this.color = AppColors.text,
  });

  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Eigener Eintrag für den Bildschirmleser, sonst verschmilzt die Zeile
    // mit der ganzen Karte.
    return MergeSemantics(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textMuted,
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
