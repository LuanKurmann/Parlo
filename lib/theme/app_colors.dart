import 'package:flutter/painting.dart';

/// Alle Farben aus dem Prototyp (docs/prototype.html) an einem Ort.
///
/// Im restlichen Code nie direkt `Color(0xFF...)` schreiben, sondern immer
/// `AppColors.xyz` verwenden. So lässt sich eine Farbe später an einer
/// einzigen Stelle ändern.
abstract final class AppColors {
  // Marke
  static const green = Color(0xFF15803D); // Hauptfarbe, Buttons
  static const greenDark = Color(0xFF0B5D2E); // Hover, Akzente
  static const lime = Color(0xFFC6F26B); // Highlights, Level-Balken
  static const greenTint = Color(0xFFE3EFE6); // helle grüne Flächen

  // Flächen
  static const background = Color(0xFFF3F6F2); // Seitenhintergrund
  static const surface = Color(0xFFFFFFFF); // Karten
  static const surfaceMuted = Color(0xFFE9EEE8); // +/- Buttons, Trennlinien

  // Text
  static const text = Color(0xFF0F1F17); // Haupttext
  static const textMuted = Color(0xFF5B665F); // Nebentext
  static const textSubtle = Color(0xFF6F7872); // noch schwächer, z. B. Labels

  // Status
  static const danger = Color(0xFFA5341C); // Strafschläge, Fehler
  static const dangerTint = Color(0xFFFBE9E4);
}
