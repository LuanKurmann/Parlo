import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/round_start.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/course_overview.dart';
import '../widgets/hole_selection_choice.dart';
import '../widgets/pfiff.dart';
import '../widgets/segmented_choice.dart';
import '../widgets/speech_bubble.dart';

/// "Neue Runde": Wieder auf dem letzten Platz spielen oder einen anderen
/// wählen.
class StartRoundScreen extends StatefulWidget {
  const StartRoundScreen({
    super.key,
    required this.courseName,
    required this.place,
    required this.course,
    required this.initialLayout,
    this.initialSelection = HoleSelection.all,
    required this.onStart,
    required this.onChooseOther,
  });

  final String courseName;
  final String place;
  final CourseDetails course;

  /// Name des zuletzt gespielten Platzes der Anlage, z. B. "18 Loch".
  final String? initialLayout;

  /// Vorgewählte Löcher auf 18-Loch-Plätzen (Einstellung "Löcher").
  final HoleSelection initialSelection;

  final void Function(CourseLayout layout, HoleSelection selection) onStart;
  final VoidCallback onChooseOther;

  @override
  State<StartRoundScreen> createState() => _StartRoundScreenState();
}

class _StartRoundScreenState extends State<StartRoundScreen> {
  late int _layoutIndex = switch (widget.course.layouts.indexWhere(
    (l) => l.name == widget.initialLayout,
  )) {
    -1 => 0,
    final i => i,
  };
  late HoleSelection _selection = widget.initialSelection;

  @override
  Widget build(BuildContext context) {
    final layouts = widget.course.layouts;
    final layout = layouts[_layoutIndex];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Row(
              children: [
                CircleBackButton(),
                SizedBox(width: 12),
                Text('NEUE RUNDE', style: AppTheme.overline),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Pfiff(mood: PfiffMood.wave, size: 96),
                const SizedBox(width: 10),
                Expanded(
                  child: SpeechBubble(text: 'Wieder auf ${widget.courseName}?'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 150,
                    child: CourseOverview(
                      course: widget.course,
                      focus: layout.boundary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.courseName,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (widget.place.isNotEmpty) widget.place,
                            '${layout.expectedHoles} Löcher',
                            if (layout.par case final par?) 'Par $par',
                          ].join(' · '),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (layouts.length > 1) ...[
              const SizedBox(height: 16),
              const Text('PLATZ', style: AppTheme.overline),
              const SizedBox(height: 8),
              SegmentedChoice(
                width: double.infinity,
                options: [for (final (i, l) in layouts.indexed) (i, l.name)],
                selected: _layoutIndex,
                onChanged: (i) => setState(() => _layoutIndex = i),
              ),
            ],
            if (layout.expectedHoles == 18) ...[
              const SizedBox(height: 16),
              HoleSelectionChoice(
                selected: _selection,
                onChanged: (s) => setState(() => _selection = s),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: layout.isComplete
                  ? () => widget.onStart(layout, _selection)
                  : null,
              child: const Text('Runde starten'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: widget.onChooseOther,
              child: const Text('Anderen Platz wählen'),
            ),
          ],
        ),
      ),
    );
  }
}
