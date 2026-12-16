import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/theme/app_colors.dart';
import 'package:parlo/theme/app_theme.dart';

void main() {
  // Ohne eigenes Theme sähen Rückfragen wie "Alle Daten löschen?" nach
  // Material-Standard aus: dünner Titel, graugrüner Hintergrund.
  test('Dialoge passen zum Rest der App', () {
    final dialog = AppTheme.light.dialogTheme;
    expect(dialog.backgroundColor, AppColors.surface);
    expect(dialog.titleTextStyle?.fontWeight, FontWeight.w800);
    expect(dialog.titleTextStyle?.fontFamily, AppTheme.fontFamily);
    expect(dialog.contentTextStyle?.color, AppColors.textMuted);
    // Gilt auch ohne Animationen.
    expect(AppTheme.motionless.dialogTheme, dialog);
  });
}
