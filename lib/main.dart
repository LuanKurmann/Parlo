import 'package:flutter/material.dart';

import 'data/demo_course.dart';
import 'models/round.dart';
import 'screens/round_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ParloApp());
}

class ParloApp extends StatelessWidget {
  const ParloApp({super.key});

  // Vorübergehend: Damit wir ohne Zusammenfassung (Schritt 4) eine Meldung
  // unten einblenden können, wenn die Runde fertig ist.
  static final _messenger = GlobalKey<ScaffoldMessengerState>();

  void _showResult(Round round) {
    final toPar = round.toPar > 0 ? '+${round.toPar}' : '${round.toPar}';
    _messenger.currentState?.showSnackBar(
      SnackBar(
        content: Text('Runde beendet: ${round.totalStrokes} Schläge ($toPar)'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parlo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scaffoldMessengerKey: _messenger,
      home: RoundScreen(round: DemoCourse.newRound(), onFinish: _showResult),
    );
  }
}
