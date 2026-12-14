import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/round.dart';
import '../models/settings.dart';
import '../services/aerial_tiles.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/hole_map.dart';
import '../widgets/hole_sheet.dart';

/// Rückblick auf ein Loch einer gespielten Runde: oben die Karte mit allen
/// Schlägen, darunter der Spielverlauf. ‹ › wechselt das Loch.
///
/// Ohne Platzdaten (Demo-Platz, Platz nicht mehr ladbar) oder ohne
/// Spiellinie für das Loch gibt es nur den Verlauf.
class HoleReviewScreen extends StatefulWidget {
  const HoleReviewScreen({
    super.key,
    required this.round,
    required this.initialIndex,
    this.course,
    this.layout,
    this.unit = DistanceUnit.meters,
    this.aerialTiles,
    this.startWithAerial = false,
    this.onAerialChanged,
  });

  final Round round;
  final int initialIndex;
  final CourseDetails? course;
  final CourseLayout? layout;
  final DistanceUnit unit;
  final AerialTiles? aerialTiles;
  final bool startWithAerial;
  final ValueChanged<bool>? onAerialChanged;

  @override
  State<HoleReviewScreen> createState() => _HoleReviewScreenState();
}

class _HoleReviewScreenState extends State<HoleReviewScreen> {
  late int _index = widget.initialIndex;
  late bool _aerial = widget.startWithAerial;

  void _step(int delta) => setState(() => _index += delta);

  @override
  Widget build(BuildContext context) {
    final holes = widget.round.holes;
    final hole = holes[_index];
    final course = widget.course;
    final mapHole = widget.layout?.hole(hole.number);
    final hasMap = course != null && mapHole != null && mapHole.hasLine;

    final history = HoleHistory(
      hole: hole,
      unit: widget.unit,
      showTitle: false,
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CircleBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.round.courseName.toUpperCase(),
                          style: AppTheme.overline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Loch ${hole.number} · Par ${hole.par}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Vorheriges Loch',
                    onPressed: _index > 0 ? () => _step(-1) : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 30),
                  ),
                  IconButton(
                    tooltip: 'Nächstes Loch',
                    onPressed: _index < holes.length - 1
                        ? () => _step(1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 30),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (hasMap) ...[
                Expanded(
                  flex: 3,
                  child: HoleMap(
                    // Neues Loch: frische Karte (Zoom zurücksetzen)
                    key: ValueKey(hole.number),
                    review: true,
                    course: course,
                    hole: mapHole,
                    shots: hole.shots,
                    onTargetChanged: (_) {},
                    unit: widget.unit,
                    aerialTiles: widget.aerialTiles,
                    aerial: _aerial,
                    onAerialChanged: (on) {
                      setState(() => _aerial = on);
                      widget.onAerialChanged?.call(on);
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Text('SPIELVERLAUF', style: AppTheme.overline),
                const SizedBox(height: 6),
                Expanded(
                  flex: 2,
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [history],
                  ),
                ),
              ] else
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      history,
                      const SizedBox(height: 16),
                      const Text(
                        'Für dieses Loch gibt es keine Karte.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
