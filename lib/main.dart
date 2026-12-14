import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'data/bundled_courses.dart';
import 'data/club_repository.dart';
import 'data/course_repository.dart';
import 'data/database.dart';
import 'data/profile_repository.dart';
import 'data/round_repository.dart';
import 'data/settings_repository.dart';
import 'legal/licenses.dart';
import 'screens/app_shell.dart';
import 'services/location_service.dart';
import 'theme/app_theme.dart';
import 'tracker/ble_tracker.dart';
import 'widgets/app_motion.dart';

void main() {
  registerLicenses();
  // Die Datenbank wird genau einmal beim Start erzeugt und dann
  // weitergereicht. Die Datei liegt im privaten Speicher der App.
  final db = AppDatabase();
  runApp(
    ParloApp(
      repository: RoundRepository(db),
      profileRepository: ProfileRepository(db),
      settingsRepository: SettingsRepository(db),
      courseRepository: CourseRepository(db, bundled: BundledCourses().load),
      clubRepository: ClubRepository(db),
      deleteAllData: db.deleteEverything,
      // ESP-Tracker nur in Debug-Versionen (versteckte Funktion)
      trackerBluetooth: kDebugMode ? BleTrackerBluetooth() : null,
    ),
  );
}

/// Stateful, weil die Einstellung "Animationen" das Theme und die
/// MediaQuery der ganzen App betrifft. AppShell meldet sie hierher.
class ParloApp extends StatefulWidget {
  const ParloApp({
    super.key,
    required this.repository,
    required this.profileRepository,
    required this.settingsRepository,
    required this.courseRepository,
    required this.clubRepository,
    this.deleteAllData,
    this.locationService,
    this.trackerBluetooth,
  });

  final RoundRepository repository;

  /// ESP-Tracker für das automatische Abholen von Runden. null = keiner.
  final TrackerBluetooth? trackerBluetooth;

  /// Standort. null = echtes GPS. Die Aufnahmen für den App Store
  /// (integration_test/store_screenshots_test.dart) setzen Positionen selbst.
  final LocationService? locationService;

  /// "Alle Daten löschen", wird an AppShell weitergereicht.
  final Future<void> Function()? deleteAllData;
  final ProfileRepository profileRepository;
  final SettingsRepository settingsRepository;
  final CourseRepository courseRepository;
  final ClubRepository clubRepository;

  @override
  State<ParloApp> createState() => _ParloAppState();
}

class _ParloAppState extends State<ParloApp> {
  bool _animations = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parlo',
      debugShowCheckedModeBanner: false,
      theme: _animations ? AppTheme.light : AppTheme.motionless,
      // builder legt etwas um alle Bildschirme, auch um die mit
      // Navigator.push geöffneten (die liegen nicht unter AppShell).
      builder: (context, child) =>
          AppMotion(enabled: _animations, child: child!),
      home: AppShell(
        repository: widget.repository,
        profileRepository: widget.profileRepository,
        settingsRepository: widget.settingsRepository,
        courseRepository: widget.courseRepository,
        clubRepository: widget.clubRepository,
        deleteAllData: widget.deleteAllData,
        locationService: widget.locationService,
        trackerBluetooth: widget.trackerBluetooth,
        onAnimationsChanged: (on) {
          if (on != _animations) setState(() => _animations = on);
        },
      ),
    );
  }
}
