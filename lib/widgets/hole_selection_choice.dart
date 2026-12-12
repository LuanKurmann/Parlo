import 'package:flutter/material.dart';

import '../models/round_start.dart';
import '../theme/app_theme.dart';
import 'segmented_choice.dart';

/// "Welche Löcher spielst du?" – nur sinnvoll auf 18-Loch-Plätzen.
class HoleSelectionChoice extends StatelessWidget {
  const HoleSelectionChoice({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final HoleSelection selected;
  final ValueChanged<HoleSelection> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('LÖCHER', style: AppTheme.overline),
        const SizedBox(height: 8),
        SegmentedChoice(
          width: double.infinity,
          options: [for (final s in HoleSelection.values) (s, s.shortLabel)],
          selected: selected,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
