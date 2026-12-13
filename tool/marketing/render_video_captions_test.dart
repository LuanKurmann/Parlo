// Zeichnet die Texteinblendungen für das Vorschauvideo als PNG mit
// durchsichtigem Hintergrund (886×1920, wie das Video).
//
//   flutter test tool/marketing/render_video_captions_test.dart
//
// Das Band liegt oben über der Statusleiste: Dort verdeckt es nichts von
// der App. Es ist in jeder Szene gleich; beim Überblenden zwischen zwei
// Szenen bleibt es stehen und nur der Text wechselt.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Szene (Name des Clips) und Text. Gleiche Reihenfolge wie im Video.
const captions = [
  ('home', 'Hoi! Bereit für eine Runde?'),
  ('scorecard', 'Schnell erfasst'),
  ('map', 'Jeder Schlag auf der Karte'),
  ('aerial', 'Luftbild von swisstopo'),
  ('finish', 'Pfiff feiert mit dir'),
  ('stats', 'Sieh, wie du besser wirst'),
  ('profile', 'Abzeichen sammeln'),
  ('courses', 'Alle Plätze der Schweiz'),
];

const _size = Size(886, 1920);

void main() {
  setUpAll(() async {
    final loader = FontLoader('PlusJakartaSans');
    loader.addFont(
      Future.value(
        ByteData.sublistView(
          File('assets/fonts/PlusJakartaSans-ExtraBold.ttf').readAsBytesSync(),
        ),
      ),
    );
    await loader.load();
  });

  for (final (name, text) in captions) {
    testWidgets('Einblendung $name', (tester) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: SizedBox.fromSize(
              size: _size,
              child: Align(alignment: Alignment.topCenter, child: _Band(text)),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('branding/video/captions/$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}

/// Dunkelgrünes Band über die ganze Breite, so hoch wie die Statusleiste
/// (62 pt auf dem iPhone, im Video 886/440 × 62 ≈ 125 Pixel).
class _Band extends StatelessWidget {
  const _Band(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      width: double.infinity,
      padding: const EdgeInsets.only(top: 22),
      decoration: const BoxDecoration(
        color: Color(0xFF0B5D2E),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(
              color: Color(0xFFC6F26B),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w800,
              fontSize: 44,
              letterSpacing: -0.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
