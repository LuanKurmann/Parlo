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
  static const greenLight = Color(0xFF17914A); // Verlauf der Home-Karte

  // Helle Hintergründe für Icons (Kacheln auf der Home-Seite)
  static const amberTint = Color(0xFFFBEFD9);
  static const blueTint = Color(0xFFE4EDFB);

  // Flächen
  static const background = Color(0xFFF3F6F2); // Seitenhintergrund
  static const surface = Color(0xFFFFFFFF); // Karten
  static const surfaceMuted = Color(0xFFE9EEE8); // +/- Buttons, Trennlinien
  static const borderMuted = Color(0xFFC9CFC9); // Rahmen von Hinweisen

  // Text
  static const text = Color(0xFF0F1F17); // Haupttext
  static const textMuted = Color(0xFF5B665F); // Nebentext
  static const textSubtle = Color(0xFF6F7872); // noch schwächer, z. B. Labels

  // Status
  static const danger = Color(0xFFA5341C); // Strafschläge, Fehler
  static const dangerTint = Color(0xFFFBE9E4);
  static const overPar = Color(0xFFC2452B); // Doppelbogey und schlechter
  static const bogeyText = Color(0xFF7A5200); // Bogey auf der Scorekarte

  // Abschlagfarben (Punkt neben dem Namen, z. B. „Gelb“)
  static const teeWhite = Color(0xFFFFFFFF);
  static const teeYellow = Color(0xFFF2C230);
  static const teeBlue = Color(0xFF2563EB);
  static const teeRed = Color(0xFFDC2626);
  static const teeBlack = Color(0xFF1F2421);
  static const teeOrange = Color(0xFFF08A24);
  static const teeGreen = Color(0xFF16A34A);

  // Fortschritt (Punkte über den Löchern)
  static const limeTint = Color(0xFFEEF8D6); // XP-Karte
  static const limeText = Color(0xFF33500A); // Text auf limeTint
  static const progressTodo = Color(0xFFDEDCD3);

  /// Weicher Schatten unter Karten, wie im Prototyp.
  /// Ein negativer spreadRadius macht den Schatten schmaler als die Karte,
  /// dadurch wirkt er weich und "schwebend".
  static const cardShadow = [
    BoxShadow(color: Color(0x0D0F1F17), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(
      color: Color(0x2E0F1F17),
      offset: Offset(0, 14),
      blurRadius: 32,
      spreadRadius: -18,
    ),
  ];
}
