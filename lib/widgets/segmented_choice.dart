import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Umschalter mit zwei oder mehr Feldern, wie im Prototyp
/// ("Meter | Yards"). Das gewählte Feld ist weiss hinterlegt.
///
/// `<T>` macht das Widget "generisch": [T] steht für den Typ der Werte,
/// z. B. `DistanceUnit`. So passt derselbe Umschalter später auch für
/// "Scorecard | GPS-Karte" oder "9 | 18".
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.width = 190,
  });

  /// Wert und Beschriftung jedes Feldes.
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: _Segment(
                label: label,
                selected: value == selected,
                onTap: () => onChanged(value),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // `inMutuallyExclusiveGroup`: Bildschirmleser sagen "1 von 2, ausgewählt",
    // wie bei Radio-Buttons.
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected ? AppColors.cardShadow : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          // Bei grosser Schrift verkleinern statt abschneiden
          // ("Scorecard" wurde sonst zu "Score").
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
