// Setzt die Store-Bilder zusammen: Überschrift + Handy mit Screenshot.
//
// Ablauf:
//   1. tool/marketing/take_screenshots.sh       (rohe Bilder vom Simulator)
//   2. flutter test tool/marketing/render_store_test.dart
//   3. tool/marketing/export_store.sh           (JPEG ohne Transparenz)
//
// Ergebnis in branding/store/:
//   appstore/  1320×2868 (iPhone 6,9″, verlangt von Apple)
//   play/      1080×1920 (Telefon, Google Play), ohne iOS-Statusleiste
//   play/feature_graphic.png 1024×500 (Google Play, Pflicht)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/widgets/pfiff.dart';

const _raw = 'branding/screenshots/raw';
const _out = 'branding/store';

const _green = Color(0xFF15803D);
const _darkGreen = Color(0xFF0B5D2E);
const _lime = Color(0xFFC6F26B);
const _ink = Color(0xFF0F1F17);

/// Reihenfolge im Store: Das erste Bild sehen die meisten, es muss
/// sofort zeigen, was Parlo kann.
const _slides = [
  (
    '01_map',
    'Jeder Schlag\nauf der Karte',
    'Distanz zum Grün, Schlägertipp und Schläge per GPS.',
  ),
  (
    '02_scorecard',
    'Schnell\nerfasst',
    'Schläge, Putts, Strafen und Fairway mit einem Tipp.',
  ),
  (
    '04_summary',
    'Pfiff feiert\nmit dir',
    'Sammle XP, steig im Level auf und knack deine Bestleistung.',
  ),
  (
    '06_stats',
    'Sieh, wie du\nbesser wirst',
    'Ergebnis-Verlauf, Putts und deine echten Schlägerdistanzen.',
  ),
  (
    '03_map_aerial',
    'Dein Platz\nim Luftbild',
    'Luftbilder von swisstopo für alle Plätze der Schweiz.',
  ),
  (
    '07_profile',
    'Abzeichen\nsammeln',
    'Level, Bag und Erfolge auf einen Blick.',
  ),
  (
    '08_courses',
    'Alle Plätze\nder Schweiz',
    'Über 100 Golfplätze, der nächste zuerst.',
  ),
  (
    '05_home',
    'Hoi! Bereit für\neine Runde?',
    'Ohne Login. Deine Daten bleiben auf deinem Handy.',
  ),
];

/// Höhe der iOS-Statusleiste im rohen Bild (Pixel). Für Google Play wird
/// sie abgeschnitten, dort wäre sie fremd.
const _statusBar = 150;

void main() {
  setUpAll(_loadFonts);
  setUp(() => Pfiff.animationsEnabled = false);

  for (final (i, (name, title, subtitle)) in _slides.indexed) {
    final number = (i + 1).toString().padLeft(2, '0');
    testWidgets('App Store $number $name', (tester) async {
      final shot = await _decode(tester, '$_raw/$name.png');
      await _render(
        tester,
        const Size(1320, 2868),
        _Slide(
          shot: shot,
          title: title,
          subtitle: subtitle,
          phoneWidth: 0.80,
          light: i.isOdd,
        ),
        '$_out/appstore/${number}_${name.substring(3)}.png',
      );
    });
    testWidgets('Google Play $number $name', (tester) async {
      final shot = await _decode(tester, '$_raw/$name.png');
      await _render(
        tester,
        const Size(1080, 1920),
        _Slide(
          shot: shot,
          title: title,
          subtitle: subtitle,
          phoneWidth: 0.70,
          cropTop: _statusBar,
          light: i.isOdd,
        ),
        '$_out/play/${number}_${name.substring(3)}.png',
      );
    });
  }

  testWidgets('Google Play Feature-Grafik', (tester) async {
    await _render(
      tester,
      const Size(1024, 500),
      const _FeatureGraphic(),
      '$_out/play/feature_graphic.png',
    );
  });
}

/// Die Schrift der App laden. Ohne das zeichnen Tests alle Texte mit
/// einer Ersatzschrift aus Kästchen ("Ahem").
Future<void> _loadFonts() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$weight.ttf')
        .readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// PNG-Datei in ein Bild umwandeln. Braucht echte Zeit (runAsync).
Future<ui.Image> _decode(WidgetTester tester, String path) async {
  final image = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    return (await codec.getNextFrame()).image;
  });
  return image!;
}

Future<void> _render(
  WidgetTester tester,
  Size size,
  Widget child,
  String path,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: DefaultTextStyle(
          style: const TextStyle(fontFamily: 'PlusJakartaSans', color: _ink),
          child: RepaintBoundary(
            key: key,
            child: SizedBox.fromSize(size: size, child: child),
          ),
        ),
      ),
    ),
  );
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Ein Store-Bild: Überschrift oben, Handy unten (läuft unten aus dem Bild).
class _Slide extends StatelessWidget {
  const _Slide({
    required this.shot,
    required this.title,
    required this.subtitle,
    required this.phoneWidth,
    this.cropTop = 0,
    this.light = false,
  });

  final ui.Image shot;
  final String title, subtitle;

  /// Breite des Handys als Anteil der Bildbreite.
  final double phoneWidth;

  /// So viele Pixel oben vom Screenshot abschneiden (Statusleiste).
  final int cropTop;

  /// Heller Hintergrund statt Grün (abwechselnd, damit die Reihe im Store
  /// lebendig wirkt).
  final bool light;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final fg = light ? _ink : Colors.white;
    final accent = light ? _green : _lime;
    final phone = w * phoneWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: light
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFF3F6F2), Color(0xFFE3EDDF)],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1C9C4E), _green, _darkGreen],
              ),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Grosser, sanfter Kreis im Hintergrund (wie die Scheibe im Icon).
          Positioned(
            right: -w * 0.35,
            top: size.height * 0.30,
            child: Container(
              width: w * 1.1,
              height: w * 1.1,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: light ? 0.10 : 0.14),
              ),
            ),
          ),
          Positioned(
            left: w * 0.08,
            right: w * 0.08,
            top: w * 0.13,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: w * 0.09,
                  height: w * 0.014,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(w),
                  ),
                ),
                SizedBox(height: w * 0.035),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w800,
                    fontSize: w * 0.085,
                    height: 1.05,
                    letterSpacing: -w * 0.002,
                    color: fg,
                  ),
                ),
                SizedBox(height: w * 0.028),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w500,
                    fontSize: w * 0.04,
                    height: 1.3,
                    color: fg.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: (w - phone) / 2,
            top: w * 0.62,
            child: _Phone(shot: shot, width: phone, cropTop: cropTop),
          ),
        ],
      ),
    );
  }
}

/// Schlichter Handy-Rahmen: dunkler Rand, runde Ecken, Schatten.
class _Phone extends StatelessWidget {
  const _Phone({required this.shot, required this.width, this.cropTop = 0});

  final ui.Image shot;
  final double width;
  final int cropTop;

  @override
  Widget build(BuildContext context) {
    final bezel = width * 0.028;
    final screenWidth = width - 2 * bezel;
    final scale = screenWidth / shot.width;
    final screenHeight = (shot.height - cropTop) * scale;
    // iPhones haben Bildschirmecken mit etwa 12.5 % der Breite als Radius.
    final radius = screenWidth * 0.125;
    return Container(
      padding: EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: const Color(0xFF111814),
        borderRadius: BorderRadius.circular(radius + bezel),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: width * 0.08,
            offset: Offset(0, width * 0.03),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: screenWidth,
          height: screenHeight,
          child: FittedBox(
            fit: BoxFit.fitWidth,
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: shot.width.toDouble(),
              height: (shot.height - cropTop).toDouble(),
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.bottomCenter,
                  maxHeight: shot.height.toDouble(),
                  child: RawImage(image: shot),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Google-Play-Feature-Grafik: Pfiff, Name und Slogan.
class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C9C4E), _green, _darkGreen],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: 40,
            top: 40,
            child: Container(
              width: 420,
              height: 420,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: Alignment(-0.3, -0.4),
                  colors: [Color(0xFFDDF89E), _lime],
                ),
              ),
            ),
          ),
          const Positioned(
            right: 90,
            top: 70,
            child: Pfiff(mood: PfiffMood.wave, size: 320),
          ),
          const Positioned(
            left: 72,
            top: 0,
            bottom: 0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Parlo',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w800,
                    fontSize: 120,
                    height: 1,
                    letterSpacing: -3,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 18),
                Text(
                  'Dein Golf-Tracker\nfür die Schweiz',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontWeight: FontWeight.w700,
                    fontSize: 40,
                    height: 1.2,
                    color: _lime,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
