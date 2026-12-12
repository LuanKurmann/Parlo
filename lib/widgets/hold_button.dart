import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// −/+ Knopf: Tippen = ein Zehntel. Gedrückt halten = läuft weiter,
/// nach etwa einer Sekunde in ganzen Schritten (10 Zehntel).
class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.symbol,
    required this.semanticLabel,
    required this.onStep,
    this.size = 56,
  });

  final String symbol;
  final String semanticLabel;

  /// Breite und Höhe in logischen Pixeln.
  final double size;

  /// Bekommt die Schrittweite in Zehnteln (1 oder 10).
  final ValueChanged<int> onStep;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> {
  Timer? _timer;
  int _ticks = 0;

  void _start() {
    _ticks = 0;
    // Timer.periodic ruft die Funktion alle 80 ms auf, bis cancel().
    _timer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      _ticks++;
      widget.onStep(_ticks > 12 ? 10 : 1);
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    // Wichtig: Läuft der Timer noch, wenn das Widget verschwindet,
    // würde er weiter feuern und auf ein totes Widget zugreifen.
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      // GestureDetector statt Button: Er meldet Beginn und Ende des
      // langen Drückens getrennt, ein normaler Button kann das nicht.
      child: GestureDetector(
        onTap: () => widget.onStep(1),
        onLongPressStart: (_) => _start(),
        onLongPressEnd: (_) => _stop(),
        onLongPressCancel: _stop,
        child: Container(
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.greenTint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            widget.symbol,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.greenDark,
            ),
          ),
        ),
      ),
    );
  }
}
