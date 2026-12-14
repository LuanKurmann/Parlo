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

## Produkt

Parlo ist eine Golf-Tracking-App für eine Person (kein Mehrspieler, vorerst kein Login, Daten lokal auf dem Gerät). UI-Sprache: Deutsch (Schweizer Ton, z. B. „Hoi“, „heisst“ mit ss).

**Design-Vorlage:** `docs/prototype.html`, ein gepackter HTML-Export. Zum Lesen die Vorlage entpacken: Zeile 284 ist ein JSON-String mit dem eigentlichen Seiten-HTML (Layout + Logik).

- Schrift „Plus Jakarta Sans“; Hauptfarben: Grün `#15803D`, Dunkelgrün `#0B5D2E`, Limette `#C6F26B`, Hintergrund `#F3F6F2`, Text `#0F1F17`, Grautext `#5B665F`
- Maskottchen „Pfiff“ (animiert, kommentiert Runden)
- Bildschirme: Onboarding (Name, Handicap), Home, Runde erfassen (Ansicht Scorecard und GPS-Karte), Zusammenfassung, Plätze (Suche, Detail), Statistik, Profil (Level, Bag, Abzeichen), Meine Runden (Detail, Loch-Verlauf), Einstellungen (Meter/Yards, 9/18 Löcher, Standardansicht, Animationen)
- Pro Loch erfasst: Schläge, Putts, Strafschläge (Wasser, Aus, Ball verloren, Unspielbar je +1, Regelverstoss +2), Fairway; auf der Karte zusätzlich einzelne Schläge mit Schläger und Distanz
- Gamification: XP pro Loch (+10, Par +10, Birdie oder besser +25), Level alle 200 XP, 6 Abzeichen

**Platzdaten:** aus OpenStreetMap (Overpass API). Lizenz ODbL, Quellenangabe „© OpenStreetMap-Mitwirkende“ in der App nötig. Datenqualität je Platz unterschiedlich.

**Reihenfolge (erledigt):** 1. Theme, 2. Datenmodell + Tests, 3. Runde erfassen (Scorecard), 4. Zusammenfassung, 5. Home + Tab-Navigation, 6. lokales Speichern, 7. Runden/Statistik/Profil/XP/Abzeichen, 8. Onboarding + Pfiff, 9. GPS-Karte mit OSM-Daten (Distanz zum Grün, Lochkarte, Schläge, Bag, Schlägerdistanzen und -tipp, Fairway-Erkennung), 10. swisstopo-Luftbild, 11. Strafschläge mit Art und Drop, 12. Einstellungen (Profil, Start mit, Löcher, Animationen, Einführung), 13. Platzdaten neu laden, 14. eigene Plätze (Platz-Editor).

**Offen:** nichts Grösseres. Ideen: Luftbild-Kacheln offline speichern.

## Befehle

- `flutter run`: App starten (Simulator oder Gerät nötig)
- `flutter analyze`: statische Code-Analyse
- `flutter test`: Tests ausführen
- `flutter pub get`: Abhängigkeiten aus `pubspec.yaml` installieren
- `dart run build_runner build`: Code neu erzeugen (z. B. `lib/data/database.g.dart`), nötig nach jeder Änderung an den Drift-Tabellen. Erzeugte `.g.dart`-Dateien werden mit committet.
- `dart run tool/build_legal_site.dart`: Webseiten Datenschutz/Impressum in `site/` neu erzeugen
- `dart run tool/fetch_course_details.dart` (`--all` für alle neu): Details aller Plätze nach `assets/course_details/` (dauert, schont den Server)
- `dart run tool/fetch_swiss_courses.dart`: Liste der Schweizer Plätze aus OSM neu erzeugen (`assets/courses_ch.json`, wird mit der App ausgeliefert)
- `flutter test tool/marketing/render_icon_test.dart`, dann `dart run flutter_launcher_icons`: App-Icon (Pfiff) neu zeichnen nach `branding/icon/` und alle Icon-Grössen für iOS/Android erzeugen. Danach `ios/Runner.xcodeproj/project.pbxproj` zurücksetzen (`git checkout`), das Tool verbiegt dort fälschlich `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS`.
- Store-Bilder: `tool/marketing/take_screenshots.sh` (echte Screenshots auf dem eigenen Simulator „Parlo Store“, iPhone 17 Pro Max 1320×2868, nach `branding/screenshots/raw/`), dann `flutter test tool/marketing/render_store_test.dart` (Rahmen und Überschriften nach `branding/store/`), dann `tool/marketing/export_store.sh` (JPEG ohne Alpha nach `branding/store/upload/`). Der Aufnahme-Test `integration_test/store_screenshots_test.dart` läuft nur mit `--dart-define=STORE_SCREENSHOTS=true`, löscht die App-Daten und nutzt ein eigenes GPS (`ParloApp.locationService`), damit iOS nie nach der Erlaubnis fragt. Nie auf dem Alltags-Simulator laufen lassen.
- Vorschauvideo (App Store): `tool/marketing/record_video.sh` (spielt `integration_test/store_video_test.dart` mit Animationen auf „Parlo Store“ und nimmt pro Szene einen Clip auf, nach `branding/video/raw/`), dann `flutter test tool/marketing/render_video_captions_test.dart` (Textbänder), dann `tool/marketing/build_video.sh` (Schnitt, Musik aus `tool/marketing/make_music.py`, nach `branding/store/upload/appstore/preview.mp4`, 886×1920, 30 fps). Szenen und Längen stehen in `build_video.sh`, Texte im Caption-Test. Seeding der Demo-Daten für Bilder und Video: `integration_test/store_demo.dart`.
- `flutter test integration_test`: Integrationstests auf Simulator/Gerät. **Achtung:** deinstalliert die App und löscht ihre Daten, vorher nachfragen.

## Speichern

Lokale Datenbank: SQLite mit `drift` (`lib/data/database.dart`, aktuell `schemaVersion` 13). Nur die Repositories (`RoundRepository`, `ProfileRepository`, `SettingsRepository`, `CourseRepository`, `ClubRepository`) greifen auf die Datenbank zu; Bildschirme arbeiten mit den Modellen in `lib/models/` und melden Änderungen per Callback an `AppShell`, das speichert.

- Bei Tabellenänderungen `schemaVersion` erhöhen, eine Migration schreiben und einen Migrationstest mit dem alten SQL-Schema (`PRAGMA user_version = N`) ergänzen.
- `createTable` legt eine Tabelle immer nach dem *heutigen* Bauplan an. Ein späteres `addColumn` auf dieselbe Tabelle nur ausführen, wenn sie vorher schon existierte (sonst „duplicate column“).
- Eine laufende Runde wird bei jeder Änderung (und gleich beim Start) als pausierte Runde gespeichert, damit sie einen Absturz übersteht.
- Strafe auf der Karte: Der Schlag in die Strafe (ins Aus, ins Wasser …) wird als `Shot` mit `drop` (Strafart) erfasst und zählt als Schlag, dazu kommt die Strafe (Golfregel: Aus = Schlag + 1, weiter als dritter Schlag vom Abschlag). `to` ist die Drop-Stelle, bei „Alte Stelle“ (`back`) gleich `from`. Rückgängig entfernt Schlag und Strafe.
- Schläger: Standard-Schläger sind Konstanten in `Club` mit festem Schlüssel (z. B. `iron7`), eigene haben den Schlüssel `custom:<id>`. In der Datenbank steht nur der Schlüssel.

## Platzdaten und Karte

- Platzliste: gebündelt in `assets/courses_ch.json` (`CourseCatalog`). Details aller Plätze ebenfalls gebündelt, gzip-gepackt in `assets/course_details/` (`BundledCourses`, erzeugt mit `dart run tool/fetch_course_details.dart`). Reihenfolge beim Öffnen: Datenbank (ergänzt/neu geladen), dann mitgeliefert, erst dann Overpass API (`lib/data/osm/`). In der Tabelle `courses` landet ein Platz erst, wenn er ergänzt oder neu geladen wird.
- „Platzdaten neu laden“ (`CourseRepository.reload`) holt den Platz neu aus OSM und behält eigene Ergänzungen (`CourseDetails.keepingEditsFrom`): OSM-Par gilt, sonst das eigene; eigene Längen und in OSM fehlende Löcher bleiben.
- Eigene Plätze (`CourseLayout.own`, z. B. ein 6-Loch-Kurzplatz, der in OSM fehlt): 1–18 Löcher (`holeCount`), liegen im selben JSON wie die OSM-Daten und bleiben beim Neu-Laden. Abschlag und Grün setzt man im Platz-Editor (`hole_placement_screen.dart`, Karte mit Norden oben, `HoleProjection.northUp`); daraus wird die Spiellinie [Abschlag, Grün].
- Testdaten: `test/fixtures/moossee_overpass.json` (Golfpark Moossee, unser Testplatz).
- Die Karte zeichnen wir selbst mit `CustomPainter` (`lib/widgets/map_painting.dart`, `hole_map.dart`), mit allen OSM-Details (Wald, Bäche, Gebäude, Bäume …). `HoleProjection` rechnet Koordinaten in Bildschirmpunkte um (Abschlag unten, Grün oben).
- Luftbild: SWISSIMAGE-Kacheln von swisstopo (`lib/services/aerial_tiles.dart`, Web-Mercator, frei mit Quellenangabe „© swisstopo“, nur Schweiz/Liechtenstein). Jede Kachel wird per Transformation an ihre Ecken auf die gedrehte Karte gelegt. Kacheln nur im Speicher (kein Offline-Cache). In Tests eine eigene `TileSource`, nie echtes Netz.
- GPS nur über das Interface `LocationService` (`lib/services/`); in Tests `FakeLocationService` aus `test/fakes/`.

## ESP-Tracker (nur Branch `esp-tracker`)

- Firmware in `hardware/tracker/` (ESP-IDF). Version: `PROJECT_VER` in `hardware/tracker/CMakeLists.txt`, bei jeder neuen Firmware erhöhen.
- App: versteckter Bildschirm `lib/screens/tracker_screen.dart`, nur in Debug-Versionen (`kDebugMode`): Einstellungen → 7× auf „Parlo <Version>“ tippen. Bluetooth-Erlaubnis nur im Debug-Manifest (`android/app/src/debug/`).
- Bluetooth über `universal_ble` (BSD). **Nicht** `flutter_blue_plus`: eigene Lizenz, kostenpflichtig für kommerzielle Apps, sendet Daten beim Bauen.
- Protokoll in `lib/tracker/tracker_protocol.dart` (Gegenstück `hardware/tracker/main/tracker_ble.c`): Update-Pakete ohne Einzel-Quittung, je mit 4 Bytes Position; der Tracker meldet `ack`/`resend`. Tests mit `FakeTrackerLink` (`test/fakes/`).
- Plätze auf den Tracker: `trackerCourseJson` (`lib/tracker/tracker_course.dart`) macht ein kompaktes JSON (pro Loch Par, Abschlag, Grün-Mitte, Umriss mit max. 24 Punkten, nur ASCII, weil die Tracker-Schrift keine Umlaute kennt). Übertragen mit Befehl `course <Bytes>` statt `begin`; der Tracker (`hardware/tracker/main/course.c`) speichert es auf der SD-Karte (`/sdcard/courses/`, 8.3-Namen) Home des Trackers = Liste der Plätze (BOOT wählen, PWR starten, oder antippen); in der Runde BOOT = Schlag hier, PWR = letzten Schlag löschen, wischen = Loch wechseln; auf dem Grün (im Umriss, raus erst 4 m daneben) Grün-Modus: zuerst mit BOOT den Ball markieren (Ende des letzten Schlags), danach BOOT = Putt, PWR = löschen; „Nicht putten“ schaltet ihn ab, bis man das Grün verlassen hat; „Putten“ (unten neben „Beenden“) schaltet ihn von Hand ein, z. B. bei ungenauem GPS, und bleibt dann bis „Nicht putten“ oder Lochwechsel; „Beenden“ antippen → Rückfrage (BOOT weiter, PWR beenden). Die Tasten sitzen rechts (PWR oben bei 25°, BOOT unten bei −25°); dort sitzt im Ring ein Limetten-Abzeichen mit Symbol (ohne Text), das zeigt, was die Taste gerade tut (`update_hints` in `ui.c`). Die laufende Runde samt Loch steht in `active.txt` und geht nach einem Neustart weiter. Schläge (Stellen pro Loch) in `/sdcard/rounds/CURRENT.TXT`, beim Beenden umbenannt in `R0001.TXT` usw. (für die spätere Übertragung in die App).
- Tracker-Anzeige: `hardware/tracker/main/ui.c` (LVGL, Plus Jakarta Sans als TTF eingebettet, Tiny TTF). LVGL-Speicher aus dem PSRAM (`lvgl_memory.c`). Das Board-Paket liegt als angepasste Kopie in `hardware/tracker/components/` (Zeichenpuffer 20 Zeilen im internen RAM, siehe `PARLO.md` dort); mit dem Original (50 Zeilen im PSRAM) fehlt dem Display der interne DMA-Block und Teile des Bilds bleiben stehen oder schwarz. Bildschirmfoto: Diagnose-Version `idf.py -DSCREENSHOT=1 build` flashen, dann `tools/screenshot.py <port> bild.png`; `tools/tracker_cmd.py <port> demo|live|home|next|boot|pwr|end` (demo = Position auf dem Fairway vortäuschen). **Nach jeder Änderung an der Anzeige** `tools/check_layout.py <port> [ordner]` laufen lassen: geht alle Ansichten durch und meldet alles, was ausserhalb des sicheren Kreises liegt (`SAFE_RADIUS` 210 px in `ui.c`, der Rand und das Gehäuse schneiden sonst ab); mit Ordner auch Bildschirmfotos, die man anschauen muss. Standort simulieren: `tools/sim_map.py <port>`, dann http://localhost:8765 (Karte mit Luftbild, Klick = Tracker steht dort, Knöpfe für BOOT/PWR/Wischen, Bildschirmfoto).
- Schläger: Die App schickt den Bag mit dem Platz (`"c": [[Schlüssel, Name, Meter], …]` in `trackerCourseJson`, Distanzen aus `clubDistances`). Nach jedem Schlag zeigt der Tracker die Schlägerwahl (`open_club` in `ui.c`): Vorschlag = Schläger mit der Distanz am nächsten am Rest bis zum Grün, BOOT oder wischen = blättern, PWR oder antippen = übernehmen, nach 8 s gilt die Anzeige. In der Runden-Datei `club <Loch> <Schlag> <Schlüssel>`. Beim Übernehmen erkennt die App das Fairway wie bei eigenen Runden (`fairwayFor` mit der Landestelle des Abschlags).
- Runden in die App: Fertige Runden (`R0001.TXT`, mit Platz-Kennung, GPS-Datum, Par/Länge pro Loch) holt die App automatisch, solange sie offen ist (nur Debug, `TrackerRoundSync` in `lib/tracker/tracker_sync.dart`, gestartet von `AppShell`: beim Start, beim Zurückkehren und jede Minute; fragt nie selbst nach der Bluetooth-Erlaubnis, pausiert während der Tracker-Bildschirm offen ist). Befehle auf dem Steuer-Kanal: `rounds`, `get R0001 <Offset>` (Stück für Stück), `sent R0001` (wird `S0001.TXT`). Erst nach dem Speichern meldet die App „übertragen“. Einlesen: `roundFromTracker` (`tracker_round.dart`): Schläge = Schlag-Stellen + Putts, nicht gespielte Löcher fallen weg, Fairway unbekannt (zählt nicht für die Quote). In der App gekennzeichnet (`Round.fromTracker`, „· Tracker“). Vom Mac: `tools/ble_tool.py rounds [--sent]`.
- Neue Firmware in die App: `hardware/tracker/tools/copy_to_app.sh` (baut und kopiert nach `assets/tracker/`). Vom Mac testen: `hardware/tracker/tools/ble_tool.py info|update <bin>`.

## Rechtliches

- Datenschutzerklärung und Impressum: `lib/legal/legal_texts.dart`, angezeigt unter Einstellungen → Rechtliches. **Anpassen, sobald die App neue Daten speichert oder einen neuen Server kontaktiert.** Dieselben Texte als Webseite (für die Stores): `dart run tool/build_legal_site.dart` schreibt `site/`, der Workflow `pages.yml` veröffentlicht sie auf https://luankurmann.github.io/Parlo/. Nach jeder Textänderung neu erzeugen, sonst schlägt `legal_site_test` fehl.
- Lizenzseite: Schrift (OFL), OSM (ODbL) und swisstopo werden in `lib/legal/licenses.dart` angemeldet.
- Jede Karte zeigt `MapAttribution` (© OpenStreetMap, mit Luftbild zusätzlich © swisstopo).
- Overpass: zuerst overpass.osm.ch (SOSM, nur Schweiz), sonst Private.coffee (erlaubt kommerzielle Nutzung). overpass-api.de bittet kommerzielle Apps, es nicht zu nutzen. Erkennbarer User-Agent. Offline gibt es sofort „Keine Verbindung“ statt Wiederholungen.
- „Alle Daten löschen“: `AppDatabase.deleteEverything` leert alle Tabellen (`allTables`), die App startet danach mit der Einführung.
- iOS: `ios/Runner/PrivacyInfo.xcprivacy` (kein Tracking, keine gesammelten Daten).

## Tests: Stolpersteine

- `StreamController` für Fake-GPS in Widget-Tests mit `sync: true` anlegen, sonst kommen Ereignisse im Test nicht rechtzeitig an. `close()` eines Controllers ohne Zuhörer nicht `await`en (hängt).
- Die Test-Schrift ist breiter als die echte: Bildschirme mit Zeilen wie „Fairway“ auf 800×1000 testen (`tester.view.physicalSize`, danach `addTearDown(tester.view.reset)`).
- Erwartete Distanzen nachrechnen (Haversine), nicht schätzen.

## Manuell testen

- iOS-Simulator: `flutter build ios --simulator --debug`, dann `xcrun simctl install`/`launch`.
- Android-Emulator „Pixel_10_Pro“: `flutter build apk --debug`, `adb install -r build/app/outputs/flutter-apk/app-debug.apk`. GPS setzen mit `adb emu geo fix <Länge> <Breite>` (Länge zuerst!). Bildschirmtexte lesen mit `adb shell uiautomator dump`.
