import 'package:flutter/material.dart';

import 'data/club_repository.dart';
import 'data/course_repository.dart';
import 'data/database.dart';
import 'data/profile_repository.dart';
import 'data/round_repository.dart';
import 'data/settings_repository.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

void main() {
  // Die Datenbank wird genau einmal beim Start erzeugt und dann
  // weitergereicht. Die Datei liegt im privaten Speicher der App.
  final db = AppDatabase();
  runApp(
    ParloApp(
      repository: RoundRepository(db),
      profileRepository: ProfileRepository(db),
      settingsRepository: SettingsRepository(db),
      courseRepository: CourseRepository(db),
      clubRepository: ClubRepository(db),
    ),
  );
}

class ParloApp extends StatelessWidget {
  const ParloApp({
    super.key,
    required this.repository,
    required this.profileRepository,
    required this.settingsRepository,
    required this.courseRepository,
    required this.clubRepository,
  });

  final RoundRepository repository;
  final ProfileRepository profileRepository;
  final SettingsRepository settingsRepository;
  final CourseRepository courseRepository;
  final ClubRepository clubRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parlo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AppShell(
        repository: repository,
        profileRepository: profileRepository,
        settingsRepository: settingsRepository,
        courseRepository: courseRepository,
        clubRepository: clubRepository,
      ),
    );
  }
}
