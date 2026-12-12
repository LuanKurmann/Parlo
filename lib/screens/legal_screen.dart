import 'package:flutter/material.dart';

import '../legal/legal_texts.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/circle_back_button.dart';

/// Ein Rechtstext (Datenschutz oder Impressum) als lesbare Seite.
class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    required this.sections,
    this.footer,
  });

  final String title;
  final List<LegalSection> sections;

  /// Kleine Zeile am Schluss, z. B. "Stand: Dezember 2026".
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Row(
              children: [
                CircleBackButton(),
                SizedBox(width: 12),
                Text('RECHTLICHES', style: AppTheme.overline),
              ],
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            for (final (heading, text) in sections) ...[
              const SizedBox(height: 20),
              // header: Bildschirmleser können von Überschrift zu
              // Überschrift springen.
              Semantics(
                header: true,
                child: Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // SelectableText: Adresse und E-Mail lassen sich kopieren.
              SelectableText(
                text,
                style: const TextStyle(fontSize: 15, height: 1.45),
              ),
            ],
            if (footer case final footer?) ...[
              const SizedBox(height: 24),
              Text(
                footer,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
