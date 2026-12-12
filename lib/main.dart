import 'package:flutter/material.dart';

import 'theme/app_colors.dart';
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
      home: const ThemePreview(),
    );
  }
}

/// Vorübergehende Seite, um das Theme zu prüfen.
/// Wird ersetzt, sobald es echte Bildschirme gibt.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key});

  @override
  Widget build(BuildContext context) {
    // Theme.of(context) holt das Theme, das MaterialApp oben gesetzt hat.
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Hoi Lena.', style: text.headlineLarge),
              const SizedBox(height: 8),
              Text(
                'Ich zähle deine Schläge, merke mir deine Runden und '
                'feiere jeden Birdie mit dir.',
                style: text.bodyLarge?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Text('Handicap', style: text.titleMedium),
                      const Spacer(),
                      Text('27.4', style: text.headlineMedium),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              FilledButton(onPressed: () {}, child: const Text('Neue Runde')),
            ],
          ),
        ),
      ),
    );
  }
}
