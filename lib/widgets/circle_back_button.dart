import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Runder, weisser Zurück-Button oben links, wie im Prototyp.
class CircleBackButton extends StatelessWidget {
  const CircleBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    // container: eigener Knoten im Bedienungshilfe-Baum. Ohne das würde
    // Flutter "Zurück" mit Text daneben (z. B. "RUNDE") zu einem Label
    // zusammenfassen.
    return Semantics(
      container: true,
      label: 'Zurück',
      button: true,
      excludeSemantics: true,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          boxShadow: AppColors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            // maybePop: schliesst den Bildschirm, falls es einen davor gibt.
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(Icons.arrow_back_rounded, size: 22),
          ),
        ),
      ),
    );
  }
}
