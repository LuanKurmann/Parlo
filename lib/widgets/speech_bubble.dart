import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Sprechblase für Pfiff. Die spitzere Ecke unten zeigt zu ihm hin.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({
    super.key,
    required this.text,
    this.pointsRight = false,
    this.color = AppColors.background,
    this.fontSize = 15,
  });

  final String text;

  /// true: Pfiff steht rechts der Blase, sonst links.
  final bool pointsRight;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    const round = Radius.circular(20);
    const tip = Radius.circular(6);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: round,
          topRight: round,
          bottomLeft: pointsRight ? round : tip,
          bottomRight: pointsRight ? tip : round,
        ),
      ),
      // AnimatedSize: Ändert sich der Text (z. B. neuer Kommentar),
      // wächst oder schrumpft die Blase weich statt zu springen.
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topLeft,
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
