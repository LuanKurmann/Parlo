import 'package:flutter/material.dart';

import 'data/database.dart';
import 'data/round_repository.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

void main() {
  // Die Datenbank wird genau einmal beim Start erzeugt und dann
  // weitergereicht. Die Datei liegt im privaten Speicher der App.
  final repository = RoundRepository(AppDatabase());
  runApp(ParloApp(repository: repository));
}

class ParloApp extends StatelessWidget {
  const ParloApp({super.key, required this.repository});

  final RoundRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parlo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AppShell(repository: repository),
    );
  }
}
