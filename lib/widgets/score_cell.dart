import 'package:flutter/material.dart';

import '../models/hole_score.dart';
import '../theme/app_colors.dart';

/// Ein Feld der Scorekarte: Lochnummer klein, Schläge gross.
/// Die Farbe zeigt das Ergebnis: grün unter Par, hellgrün Par,
/// gelblich Bogey, rötlich Doppelbogey und schlechter.
class ScoreCell extends StatelessWidget {
  const ScoreCell({super.key, required this.hole, this.onTap});

  final HoleScore hole;

  /// Optional: antippbar (z. B. für den Loch-Verlauf).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Ein Record mit drei Farben, je nach Ergebnis zum Par.
    final (background, text, number) = switch (hole.toPar) {
      < 0 => (AppColors.green, Colors.white, Colors.white),
      0 => (AppColors.greenTint, AppColors.greenDark, AppColors.textMuted),
      1 => (AppColors.amberTint, AppColors.bogeyText, AppColors.textMuted),
      _ => (AppColors.dangerTint, AppColors.danger, AppColors.textMuted),
    };

    final cell = Semantics(
      label: 'Loch ${hole.number}: ${hole.strokes} Schläge, ${hole.scoreName}',
      button: onTap != null,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${hole.number}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: number,
              ),
            ),
            Text(
              '${hole.strokes}',
              style: TextStyle(
                fontSize: 19,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: text,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return cell;
    return GestureDetector(onTap: onTap, child: cell);
  }
}
