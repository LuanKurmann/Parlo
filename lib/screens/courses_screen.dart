import 'package:flutter/material.dart';

import '../models/course_summary.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/pfiff.dart';

/// Tab "Plätze": alle Schweizer Golfplätze mit Suche.
///
/// Stateful wegen des Suchfelds: Der eingegebene Text ist Zustand,
/// der die angezeigte Liste bestimmt.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, required this.courses, this.onOpenCourse});

  final List<CourseSummary> courses;

  /// Tippen auf einen Platz. null = Detail-Seite gibt es noch nicht.
  final ValueChanged<CourseSummary>? onOpenCourse;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    // Bei jedem Tastendruck neu filtern. Bei gut 100 Plätzen dauert das
    // Bruchteile einer Millisekunde, ein Zwischenspeicher lohnt sich nicht.
    final results = searchCourses(widget.courses, _query);
    final count = results.length == 1 ? '1 PLATZ' : '${results.length} PLÄTZE';

    return SafeArea(
      bottom: false,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        // Beim Scrollen die Tastatur einklappen, damit man die Liste sieht.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        // Kopf (Titel, Suche, Anzahl) + Plätze + Quellenangabe.
        itemCount: results.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _Header(
              count: count,
              onChanged: (q) => setState(() => _query = q),
              empty: results.isEmpty,
            );
          }
          if (index == results.length + 1) return const _Attribution();
          final course = results[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CourseTile(
              course: course,
              onTap: widget.onOpenCourse == null
                  ? null
                  : () => widget.onOpenCourse!(course),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.count,
    required this.onChanged,
    required this.empty,
  });

  final String count;
  final ValueChanged<String> onChanged;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Plätze', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 14),
        _SearchField(onChanged: onChanged),
        const SizedBox(height: 14),
        if (empty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              children: [
                Pfiff(mood: PfiffMood.sad, size: 110),
                SizedBox(height: 12),
                Text(
                  'Keinen Platz gefunden',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text(
                  'Versuch einen anderen Namen oder Ort.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else ...[
          Text(count, style: AppTheme.overline),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Weisses, rundes Suchfeld mit Lupe, wie im Prototyp.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(27),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: AppColors.textSubtle),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              // "Suchen"-Taste statt Enter auf der Tastatur.
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                hintText: 'Platz oder Ort suchen',
                // Das Theme zeichnet sonst einen Rahmen und Hintergrund.
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({required this.course, required this.onTap});

  final CourseSummary course;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      // Eigenes Material, damit die Tipp-Welle (InkWell) auf der weissen
      // Karte sichtbar ist.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.greenTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.golf_course_rounded,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        course.place,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSubtle,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Quellenangabe, von der ODbL-Lizenz verlangt.
class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 6),
      child: Text(
        'Platzdaten © OpenStreetMap-Mitwirkende',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: AppColors.textSubtle),
      ),
    );
  }
}
