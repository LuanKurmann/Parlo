import 'package:flutter/material.dart';

import '../models/course_summary.dart';
import '../models/geo_point.dart';
import '../models/settings.dart';
import '../services/location_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/pfiff.dart';

/// Tab "Plätze": alle Schweizer Golfplätze mit Suche.
///
/// Stateful wegen des Suchfelds: Der eingegebene Text ist Zustand,
/// der die angezeigte Liste bestimmt.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({
    super.key,
    required this.courses,
    this.onOpenCourse,
    this.position,
    this.locationAccess,
    this.onRequestLocation,
    this.onOpenLocationSettings,
    this.distanceUnit = DistanceUnit.meters,
  });

  final List<CourseSummary> courses;

  /// Aktueller Standort. Ist er bekannt, wird nach Entfernung sortiert.
  final GeoPoint? position;

  /// Stand der Standort-Erlaubnis. null = noch unbekannt (keine Karte).
  final LocationAccess? locationAccess;
  final VoidCallback? onRequestLocation;
  final VoidCallback? onOpenLocationSettings;
  final DistanceUnit distanceUnit;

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
    final position = widget.position;
    final found = searchCourses(widget.courses, _query);
    final results = position == null ? found : sortByDistance(found, position);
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
              count: position == null ? count : '$count · NÄCHSTE ZUERST',
              onChanged: (q) => setState(() => _query = q),
              empty: results.isEmpty,
              locationCard: _locationCard(),
            );
          }
          if (index == results.length + 1) return const _Attribution();
          final course = results[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CourseTile(
              course: course,
              distance: position == null
                  ? null
                  : formatTravelDistance(
                      course.location.distanceTo(position),
                      widget.distanceUnit,
                    ),
              onTap: widget.onOpenCourse == null
                  ? null
                  : () => widget.onOpenCourse!(course),
            ),
          );
        },
      ),
    );
  }

  /// Hinweis zur Standort-Erlaubnis, oder null, wenn keiner nötig ist.
  Widget? _locationCard() => switch (widget.locationAccess) {
    LocationAccess.denied => _LocationCard(
      text: 'Plätze in deiner Nähe zuerst anzeigen?',
      button: 'Standort freigeben',
      onTap: widget.onRequestLocation,
    ),
    LocationAccess.deniedForever => _LocationCard(
      text: 'Der Standort ist für Parlo ausgeschaltet.',
      button: 'Einstellungen öffnen',
      onTap: widget.onOpenLocationSettings,
    ),
    LocationAccess.serviceOff => const _LocationCard(
      text: 'Die Ortungsdienste deines Handys sind ausgeschaltet.',
    ),
    LocationAccess.granted || null => null,
  };
}

class _Header extends StatelessWidget {
  const _Header({
    required this.count,
    required this.onChanged,
    required this.empty,
    this.locationCard,
  });

  final String count;
  final ValueChanged<String> onChanged;
  final bool empty;
  final Widget? locationCard;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Plätze', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 14),
        _SearchField(onChanged: onChanged),
        const SizedBox(height: 14),
        if (locationCard case final card?) ...[
          card,
          const SizedBox(height: 14),
        ],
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
  const _CourseTile({required this.course, required this.onTap, this.distance});

  final CourseSummary course;
  final VoidCallback? onTap;

  /// Entfernung als Text, z. B. "4.2 km". null = Standort unbekannt.
  final String? distance;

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
                      if (distance case final d?)
                        Text(
                          d,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green,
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

/// Hinweis mit Knopf, z. B. "Standort freigeben".
class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.text, this.button, this.onTap});

  final String text;
  final String? button;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(20),
      ),
      // Knopf unter dem Text statt daneben: Auf schmalen Handys reicht
      // die Breite sonst nicht (Text und Knopf sind beide lang).
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.near_me_rounded, color: AppColors.green),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.greenDark,
                  ),
                ),
                if (button case final label?)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: onTap, child: Text(label)),
                  ),
              ],
            ),
          ),
        ],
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
