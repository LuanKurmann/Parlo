import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/course_tee.dart';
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
import '../widgets/tee_choice.dart';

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
    this.initialTee,
    required this.onStart,
    required this.onSaveCourse,
    required this.onChooseOther,
  });

  final String courseName;
  final String place;
  final CourseDetails course;

  /// Name des zuletzt gespielten Platzes der Anlage, z. B. "18 Loch".
  final String? initialLayout;

  /// Vorgewählte Löcher auf 18-Loch-Plätzen (Einstellung "Löcher").
  final HoleSelection initialSelection;

  /// Abschlag der letzten Runde auf dieser Anlage.
  final String? initialTee;

  final void Function(
    CourseLayout layout,
    HoleSelection selection,
    CourseTee? tee,
  )
  onStart;

  /// Ein neuer oder geänderter Abschlag: Anlage speichern.
  final ValueChanged<CourseDetails> onSaveCourse;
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
  late String? _tee = widget.initialTee;

  /// Eigene Kopie der Anlage: Ein neuer Abschlag soll sofort erscheinen.
  late CourseDetails _course = widget.course;

  Future<void> _addTee(CourseLayout layout) async {
    final result = await addTee(context, layout);
    if (result == null || !mounted) return;
    final (updated, name) = result;
    final course = _course.withLayout(_layoutIndex, updated);
    setState(() {
      _course = course;
      _tee = name;
    });
    widget.onSaveCourse(course);
  }

  @override
  Widget build(BuildContext context) {
    final layouts = _course.layouts;
    final layout = layouts[_layoutIndex];
    final tee = layout.tee(_tee);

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
                      course: _course,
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
                            if (tee != null) 'Abschlag ${tee.name}',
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
            const SizedBox(height: 16),
            TeeChoice(
              tees: layout.tees,
              selected: tee?.name,
              onChanged: (name) => setState(() => _tee = name),
              onAdd: () => _addTee(layout),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: layout.isComplete
                  ? () => widget.onStart(layout, _selection, tee)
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
