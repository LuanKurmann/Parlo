import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Das zentrale Theme der App.
///
/// Ein Theme legt fest, wie Standard-Widgets (Text, Buttons, Karten, ...)
/// aussehen, ohne dass man jedem Widget einzeln Farben und Schriften gibt.
abstract final class AppTheme {
  static const fontFamily = 'PlusJakartaSans'; // Name aus pubspec.yaml

  /// Kleine graue Überschrift in Grossbuchstaben (z. B. "LETZTE RUNDE").
  /// Grossbuchstaben selbst setzen: `'Text'.toUpperCase()`.
  static const overline = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
    color: AppColors.textSubtle,
  );

  static ThemeData get light {
    // Das ColorScheme ist die Farbpalette von Material 3. Viele Widgets
    // lesen ihre Farben automatisch von hier (z. B. primary für Buttons).
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.green,
      onPrimary: Colors.white,
      secondary: AppColors.lime,
      onSecondary: AppColors.text,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textMuted,
      error: AppColors.danger,
      errorContainer: AppColors.dangerTint,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: _textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(58),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
      ),
      // Rückfragen (z. B. "Alle Daten löschen?") wie die Karten: weiss,
      // runde Ecken, fetter Titel. surfaceTintColor: transparent, sonst
      // färbt Material 3 den Hintergrund leicht mit der Hauptfarbe ein.
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          color: AppColors.text,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 15,
          height: 1.4,
          color: AppColors.textMuted,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  // Schriftgrössen aus dem Prototyp. Negativer letterSpacing macht grosse
  // Titel kompakter (im Prototyp in "em" angegeben, hier in Pixeln).
  static const _textTheme = TextTheme(
    headlineLarge: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.2,
      height: 1.08,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.0,
      height: 1.12,
    ),
    titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    bodyLarge: TextStyle(fontSize: 17, height: 1.45),
    bodyMedium: TextStyle(fontSize: 15, height: 1.4),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
  );

  /// Wie [light], aber neue Bildschirme erscheinen sofort, ohne
  /// Übergang (Einstellung "Animationen" aus).
  static ThemeData get motionless => light.copyWith(
    // Nicht const: Eine for-Schleife in einer Map geht nur zur Laufzeit.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values) platform: _NoTransition(),
      },
    ),
  );
}

/// Seitenübergang, der nichts tut: Der neue Bildschirm ist einfach da.
class _NoTransition extends PageTransitionsBuilder {
  const _NoTransition();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
