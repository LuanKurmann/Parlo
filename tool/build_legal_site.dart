// Erzeugt die Webseiten "Datenschutz" und "Impressum" für GitHub Pages
// aus denselben Texten wie die App (lib/legal/legal_texts.dart).
//
// Aufruf: dart run tool/build_legal_site.dart
// Schreibt nach site/. Die Dateien werden mit committet; der Workflow
// .github/workflows/pages.yml veröffentlicht sie. Ein Test prüft, dass
// sie zum aktuellen Text passen.
import 'dart:io';

import 'package:parlo/legal/legal_texts.dart';

void main() {
  for (final MapEntry(key: name, value: html) in buildLegalSite().entries) {
    File('site/$name').writeAsStringSync(html);
    stdout.writeln('site/$name');
  }
}

/// Dateiname -> HTML.
Map<String, String> buildLegalSite() => {
  'index.html': _page(
    title: 'Datenschutz',
    sections: privacySections,
    footer: 'Stand: $privacyDate',
  ),
  'impressum.html': _page(title: 'Impressum', sections: imprintSections),
};

String _page({
  required String title,
  required List<LegalSection> sections,
  String? footer,
}) {
  final body = StringBuffer();
  for (final (heading, text) in sections) {
    body.writeln('<h2>${_escape(heading)}</h2>');
    // Leerzeile = neuer Absatz, einfacher Umbruch = <br>.
    for (final paragraph in text.split('\n\n')) {
      body.writeln('<p>${_escape(paragraph).replaceAll('\n', '<br>')}</p>');
    }
  }
  if (footer != null) body.writeln('<p class="muted">${_escape(footer)}</p>');
  // Gilt nur für die Webseite, nicht für die App.
  body.writeln(
    '<p class="muted">Diese Webseite liefert GitHub Pages aus (GitHub Inc., '
    'USA). Beim Aufruf verarbeitet GitHub technische Daten wie deine '
    'IP-Adresse, siehe die Datenschutzerklärung von GitHub. Die Seite '
    'selbst setzt keine Cookies und lädt nichts von Dritten.</p>',
  );

  // Bewusst ohne externe Schriften, Skripte oder Bilder: Die Seite selbst
  // soll keine Daten an Dritte schicken (z. B. Google Fonts).
  return '''
<!DOCTYPE html>
<html lang="de-CH">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$title · Parlo</title>
<style>
  :root { color-scheme: light; }
  body {
    margin: 0; background: #F3F6F2; color: #0F1F17;
    font: 16px/1.55 -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto,
      "Helvetica Neue", Arial, sans-serif;
  }
  main { max-width: 680px; margin: 0 auto; padding: 32px 20px 48px; }
  header { display: flex; align-items: baseline; gap: 16px; flex-wrap: wrap; }
  .brand { color: #15803D; font-weight: 800; letter-spacing: .02em; }
  nav a { color: #0B5D2E; margin-right: 14px; font-weight: 600; }
  h1 { font-size: 34px; margin: 18px 0 8px; }
  h2 { font-size: 18px; margin: 28px 0 6px; }
  p { margin: 0 0 10px; }
  .muted { color: #5B665F; font-size: 14px; margin-top: 28px; }
</style>
</head>
<body>
<main>
<header>
  <span class="brand">PARLO</span>
  <nav><a href="index.html">Datenschutz</a><a href="impressum.html">Impressum</a></nav>
</header>
<h1>$title</h1>
$body</main>
</body>
</html>
''';
}

String _escape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
