/// Texte für "Rechtliches" in den Einstellungen.
///
/// Absätze als Liste von (Überschrift, Text). Ändert sich, was die App
/// sendet oder speichert (neuer Server, neue Daten), muss die
/// Datenschutzerklärung hier angepasst werden.
library;

/// Verantwortlich für die App (erscheint auch auf der Webseite, siehe
/// tool/build_legal_site.dart).
const legalName = 'Luan Kurmann';
const legalEmail = 'luan@kurmann.dev';
const legalAddress = 'Bridelstrasse 4, 3008 Bern, Schweiz';

/// Stand der Datenschutzerklärung.
const privacyDate = 'Dezember 2026';

typedef LegalSection = (String title, String text);

const privacySections = <LegalSection>[
  (
    'Kurz gesagt',
    'Parlo speichert deine Daten nur auf deinem Gerät. Es gibt kein Konto, '
        'keine Werbung, kein Tracking und keine Analyse-Dienste. Der '
        'Entwickler erhält keine deiner Daten.',
  ),
  ('Verantwortlich', '$legalName\n$legalAddress\n$legalEmail'),
  (
    'Was auf deinem Gerät gespeichert wird',
    'Dein Name und dein Handicap, deine Runden (Schläge, Putts, '
        'Strafschläge, auf der Karte erfasste Schläge mit ihren '
        'GPS-Punkten), dein Bag mit eigenen Schlägern, geladene und selbst '
        'ergänzte Plätze sowie deine Einstellungen. Die Daten liegen im '
        'geschützten Speicher der App und verlassen das Gerät nicht, '
        'ausser auf dem iPhone in deinem eigenen iCloud-Backup (siehe '
        'unten).',
  ),
  (
    'Standort',
    'Nur wenn du es erlaubst und nur während du die App benutzt. Parlo '
        'braucht den Standort für Plätze in der Nähe, die Distanz zum Grün '
        'und um Schläge auf der Karte zu erfassen. Deine Position wird '
        'nicht übers Internet gesendet. Die Erlaubnis kannst du jederzeit '
        'in den Einstellungen des Handys zurücknehmen.',
  ),
  (
    'Internetverbindungen',
    'Für zwei Funktionen ruft die App Daten von fremden Servern ab. Dabei '
        'sieht der Betreiber, wie bei jedem Abruf im Internet, deine '
        'IP-Adresse, die Uhrzeit und technische Angaben zur Anfrage. Name, '
        'Handicap, Runden oder deine GPS-Position werden nie gesendet.\n\n'
        'Platzdaten: Die Daten der Schweizer Golfplätze sind in der App '
        'enthalten, das Öffnen eines Platzes braucht kein Internet. Nur wenn '
        'du „Platzdaten neu laden“ tippst oder einen Platz öffnest, der neuer '
        'ist als deine App-Version, fragt die App die Daten bei der Overpass '
        'API des Vereins Swiss '
        'OpenStreetMap Association (SOSM, Schweiz, overpass.osm.ch) ab. Ist '
        'dieser Server nicht erreichbar, bei Private.coffee (Verein nach '
        'österreichischem Recht, overpass.private.coffee). Gesendet wird, '
        'welcher Platz geladen werden soll.\n\n'
        'Luftbilder: Mit eingeschaltetem Luftbild lädt die App Bildkacheln '
        'beim Bundesamt für Landestopografie swisstopo (Wabern, Schweiz, '
        'wmts.geo.admin.ch). Aus den abgerufenen Kacheln ist ersichtlich, '
        'welcher Ausschnitt angezeigt wird, also ungefähr, auf welchem '
        'Platz du spielst. Ohne Luftbild entfällt dieser Abruf.\n\n'
        'Für diese Abrufe gelten zusätzlich die Datenschutzbestimmungen '
        'der Betreiber. Rechtsgrundlage nach DSGVO ist Art. 6 Abs. 1 '
        'lit. b (du nutzt die Funktion) bzw. lit. f (berechtigtes '
        'Interesse am Betrieb der App).',
  ),
  (
    'Backups',
    'Android: Parlo nimmt nicht am Google-Backup teil, auch nicht an der '
        'Übertragung auf ein neues Handy. Die Daten bleiben auf dem Gerät.'
        '\n\n'
        'iPhone: Hast du iCloud-Backup eingeschaltet, sichert iOS auch die '
        'Daten von Parlo. Dafür ist Apple verantwortlich, nach deren '
        'Bestimmungen. Du kannst das Backup für Parlo in den Einstellungen '
        'des iPhones ausschalten.',
  ),
  (
    'Wie lange die Daten bleiben',
    'Bis du sie löschst: einzeln in der App, alle auf einmal mit „Alle '
        'Daten löschen“ in den Einstellungen, oder indem du die App '
        'entfernst.',
  ),
  (
    'Deine Rechte',
    'Nach dem Schweizer Datenschutzgesetz (DSG) und der DSGVO hast du das '
        'Recht auf Auskunft, Berichtigung, Löschung, Einschränkung, '
        'Datenübertragbarkeit und Widerspruch. Da alle Daten bei dir '
        'liegen, kannst du die meisten davon direkt in der App ausüben. '
        'Bei Fragen schreib an $legalEmail.\n\n'
        'Du kannst dich ausserdem bei einer Aufsichtsbehörde beschweren, in '
        'der Schweiz beim Eidgenössischen Datenschutz- und '
        'Öffentlichkeitsbeauftragten (EDÖB), in der EU bei der Behörde '
        'deines Wohnsitzes.',
  ),
];

const imprintSections = <LegalSection>[
  ('Anbieter', '$legalName\n$legalAddress'),
  ('Kontakt', legalEmail),
  (
    'Haftung',
    'Distanzen, Platzdaten und Luftbilder sind ohne Gewähr. Platzdaten '
        'stammen von Freiwilligen (OpenStreetMap) und können ungenau oder '
        'veraltet sein. Massgebend sind die Angaben auf dem Platz und die '
        'Golfregeln.',
  ),
  (
    'Quellen',
    'Platzdaten © OpenStreetMap-Mitwirkende, Open Database License '
        '(ODbL). Luftbilder © swisstopo. Schrift Plus Jakarta Sans, SIL '
        'Open Font License. Details unter „Lizenzen und Quellen“.',
  ),
];
