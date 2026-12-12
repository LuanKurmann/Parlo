import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Quadratischer Button für − und + (Schläge, Putts, Strafschläge).
class SquareButton extends StatelessWidget {
  const SquareButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.size = 46,
    this.primary = false,
  });

  final String label;

  /// Wird von Screenreadern vorgelesen (statt nur "−" oder "+").
  final String semanticLabel;
  final VoidCallback onPressed;
  final double size;

  /// Grün statt grau, für die wichtigste Aktion.
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      excludeSemantics: true,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          // Das Theme setzt Buttons auf volle Breite. Hier überschreiben,
          // sonst würde der Button die ganze Zeile füllen wollen.
          minimumSize: Size.zero,
          fixedSize: Size.square(size),
          padding: EdgeInsets.zero,
          backgroundColor: primary ? AppColors.green : AppColors.surfaceMuted,
          foregroundColor: primary ? Colors.white : AppColors.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(size * 0.32),
          ),
          textStyle: TextStyle(
            fontSize: size * 0.52,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}
