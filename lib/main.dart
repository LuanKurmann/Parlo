import 'package:flutter/material.dart';

import 'data/demo_course.dart';
import 'screens/round_screen.dart';
import 'screens/summary_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ParloApp());
}

class ParloApp extends StatelessWidget {
  const ParloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parlo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Builder gibt uns einen `context` unterhalb von MaterialApp.
      // Nur damit funktioniert Navigator.of(context).
      home: Builder(builder: _roundPage),
    );
  }
}

// Vorübergehender Ablauf bis Schritt 5 (Home):
// Runde -> Zusammenfassung -> "Fertig" -> neue Runde.
//
// pushReplacement ersetzt den aktuellen Bildschirm durch einen neuen.
// (push würde ihn darüberlegen, mit "Zurück" käme man wieder hin.)

Widget _roundPage(BuildContext context) {
  return RoundScreen(
    round: DemoCourse.newRound(),
    onFinish: (round) => Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => SummaryScreen(
          round: round,
          onDone: () => Navigator.of(context)
              .pushReplacement(MaterialPageRoute<void>(builder: _roundPage)),
        ),
      ),
    ),
  );
}
