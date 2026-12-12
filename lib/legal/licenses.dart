import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Meldet Lizenzen, die Flutter nicht von selbst kennt, bei der
/// Lizenzseite an (`showLicensePage`). Pakete aus pubspec.yaml erscheinen
/// dort automatisch, die Schrift und die Datenquellen nicht.
///
/// `LicenseRegistry.addLicense` nimmt eine Funktion, die erst beim Öffnen
/// der Lizenzseite läuft: So wird die Schrift-Lizenz nicht schon beim
/// Start gelesen.
void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Plus Jakarta Sans',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield const LicenseEntryWithLineBreaks(['OpenStreetMap'], _osm);
    yield const LicenseEntryWithLineBreaks([
      'swisstopo SWISSIMAGE',
    ], _swisstopo);
  });
}

const _osm = '''
Platzdaten © OpenStreetMap-Mitwirkende.

Die Liste der Golfplätze und die Platzdetails stammen aus OpenStreetMap und
stehen unter der Open Database License (ODbL) 1.0. Die mit der App
ausgelieferte Platzliste ist eine aus OpenStreetMap abgeleitete Datenbank
und steht ebenfalls unter der ODbL.

https://www.openstreetmap.org/copyright
https://opendatacommons.org/licenses/odbl/1-0/''';

const _swisstopo = '''
Luftbilder © swisstopo (Bundesamt für Landestopografie).

SWISSIMAGE wird über die Geodienste des Bundes (wmts.geo.admin.ch) geladen
und gemäss den Nutzungsbedingungen für freie Geodaten und Geodienste (OGD)
mit Quellenangabe verwendet.

https://www.swisstopo.admin.ch/de/nutzungsbedingungen-kostenlose-geodaten-und-geodienste''';
