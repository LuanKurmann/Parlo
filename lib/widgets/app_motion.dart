import 'package:flutter/widgets.dart';

/// Schaltet Animationen für alles darunter ab, wenn [enabled] false ist.
///
/// Flutter kennt dafür die Angabe `MediaQuery.disableAnimations`; das
/// Handy setzt sie bei "Bewegung reduzieren". Widgets wie Pfiff lesen sie
/// und bleiben dann ruhig. Wir setzen sie zusätzlich, wenn man die
/// Animationen in der App ausschaltet.
class AppMotion extends StatelessWidget {
  const AppMotion({super.key, required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Immer ein MediaQuery einsetzen, auch wenn sich nichts ändert: Würde
    // es mal da sein und mal nicht, baute Flutter alles darunter neu auf
    // (und die offenen Bildschirme wären weg).
    return MediaQuery(
      data: media.copyWith(
        disableAnimations: media.disableAnimations || !enabled,
      ),
      child: child,
    );
  }
}
