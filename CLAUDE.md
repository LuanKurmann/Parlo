# CLAUDE.md

## Arbeitsregeln

1. **Immer nachfragen bei Unklarheiten.** Wenn du Fragen hast oder unsicher bist, frag nach, bevor du etwas umsetzt. Nicht raten.
2. **In kleinen Schritten arbeiten und alles gut erklären.** Ich kenne Flutter kaum und möchte es lernen und verstehen. Setze Änderungen deshalb in kleinen, nachvollziehbaren Schritten um und erkläre nach jedem Schritt:
   - was gemacht wurde,
   - wie es funktioniert (die zugrunde liegenden Flutter-/Dart-Konzepte),
   - welche Probleme aufgetreten sind oder auftreten können,
   - was schwierig oder ungewöhnlich ist und worauf ich achten sollte.

3. **CI aktuell halten.** Die GitHub-Actions-CI (`.github/workflows/ci.yml`) ergänzen, sobald es sinnvoll ist, z. B. `flutter test` sobald es Tests gibt, oder Builds sobald die App wächst. Vorher kurz nachfragen.

## Projekt

- Flutter-App `parlo`, Bundle-ID `dev.kurmann.parlo`
- Plattformen: iOS und Android
- Einstiegspunkt: `lib/main.dart`
- Das Git-Repo nutzt **SHA-256** (bewusste Entscheidung). Deshalb in der CI kein `actions/checkout` verwenden, sondern den eigenen Checkout-Schritt in `ci.yml`.

## Befehle

- `flutter run`: App starten (Simulator oder Gerät nötig)
- `flutter analyze`: statische Code-Analyse
- `flutter test`: Tests ausführen
- `flutter pub get`: Abhängigkeiten aus `pubspec.yaml` installieren
