// Zeichnet das App-Icon mit dem echten Pfiff-Widget und speichert es als PNG.
//
// Ausführen:  flutter test tool/marketing/render_icon_test.dart
// Danach:     dart run flutter_launcher_icons
//
// Warum ein "Test"? Nur die Test-Umgebung kann Widgets ohne Gerät zeichnen.
// Die Datei liegt bewusst in tool/, damit `flutter test` (und die CI) sie
// nicht automatisch mitlaufen lässt.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parlo/widgets/pfiff.dart';

const _size = 1024.0;
const _green = Color(0xFF15803D);
const _darkGreen = Color(0xFF0B5D2E);
const _lime = Color(0xFFC6F26B);
const _out = 'branding/icon';

void main() {
  setUp(() => Pfiff.animationsEnabled = false);

  testWidgets('App-Icon (iOS, voll)', (tester) async {
    await _render(
      tester,
      const Stack(children: [_Background(), _Badge()]),
      '$_out/icon.png',
    );
  });

  testWidgets('Android adaptiv: Hintergrund', (tester) async {
    await _render(tester, const _Background(), '$_out/background.png');
  });

  testWidgets('Android adaptiv: Vordergrund', (tester) async {
    // Android schneidet adaptive Icons je nach Gerät rund, eckig oder
    // tropfenförmig zu. Sicher sichtbar ist nur ein Kreis mit ~61 % des
    // Durchmessers. Deshalb dasselbe Motiv, verkleinert und rund beschnitten.
    await _render(
      tester,
      Transform.scale(scale: 0.74, child: _Badge(clip: true)),
      '$_out/foreground.png',
    );
  });

  testWidgets('Vorschau in kleinen Grössen (nicht für den Store)', (
    tester,
  ) async {
    // So erscheint das Icon etwa auf dem Homescreen: iOS rundet die Ecken
    // (rund 22 % der Breite), Android zeigt meist einen Kreis.
    Widget icon(double px, {bool round = false}) => ClipRRect(
      borderRadius: BorderRadius.circular(round ? px / 2 : px * 0.225),
      child: SizedBox.square(
        dimension: px,
        child: FittedBox(
          child: SizedBox.square(
            dimension: _size,
            child: round
                ? const Stack(children: [_Background(), _Badge(clip: true)])
                : const Stack(children: [_Background(), _Badge()]),
          ),
        ),
      ),
    );
    await _render(
      tester,
      ColoredBox(
        color: const Color(0xFF3A3F47),
        child: Center(
          child: Wrap(
            spacing: 48,
            runSpacing: 48,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final px in [240.0, 120.0, 60.0]) icon(px),
              for (final px in [240.0, 120.0, 60.0]) icon(px, round: true),
            ],
          ),
        ),
      ),
      '$_out/preview.png',
    );
  });
}

Future<void> _render(WidgetTester tester, Widget child, String path) async {
  tester.view.physicalSize = const Size(_size, _size);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox.square(dimension: _size, child: child),
        ),
      ),
    ),
  );

  // toImage braucht echte Zeit (runAsync), im normalen Test steht sie still.
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(path)..parent.createSync(recursive: true);
    file.writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Grüner Verlauf als Hintergrund.
class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1C9C4E), _green, _darkGreen],
        ),
      ),
      child: SizedBox.expand(),
    );
  }
}

/// Limetten-Scheibe mit Pfiff davor. Grün (Mütze) auf Limette hat viel
/// mehr Kontrast als Grün auf Grün.
class _Badge extends StatelessWidget {
  const _Badge({this.clip = false});

  /// Pfiff an der Scheibe abschneiden (für Android).
  final bool clip;

  static const _radius = 400.0;

  @override
  Widget build(BuildContext context) {
    // Pfiff zeichnet in einem 200er-Raster: Kopfmitte bei (100, 70),
    // Mützenspitze bei y 8, Körper bis y 199.
    const pfiffSize = 940.0;
    const scale = pfiffSize / 200;
    const left = _size / 2 - 100 * scale;
    const top = _size * 0.43 - 70 * scale;

    final content = Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Center(
          child: Container(
            width: _radius * 2,
            height: _radius * 2,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: Alignment(-0.3, -0.4),
                colors: [Color(0xFFDDF89E), _lime],
              ),
            ),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: Pfiff(mood: PfiffMood.wave, size: pfiffSize),
        ),
        // Ein Fairway-Hügel verdeckt Bauch und Schwanz.
        const Positioned.fill(child: CustomPaint(painter: _HillPainter())),
      ],
    );
    if (!clip) return SizedBox.square(dimension: _size, child: content);
    return SizedBox.square(
      dimension: _size,
      child: Center(
        child: ClipOval(
          child: SizedBox.square(
            dimension: _radius * 2,
            child: OverflowBox(
              maxWidth: _size,
              maxHeight: _size,
              child: SizedBox.square(dimension: _size, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sanfter Hügel am unteren Rand mit gemähten Streifen und Limetten-Kante.
class _HillPainter extends CustomPainter {
  const _HillPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final hill = Path()
      ..moveTo(0, h * 0.80)
      ..quadraticBezierTo(w * 0.5, h * 0.66, w, h * 0.80)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      hill,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, h * 0.7), Offset(0, h), const [
          Color(0xFF1C9C4E),
          _darkGreen,
        ]),
    );
    // Mähstreifen: abwechselnd hellere Bänder, auf den Hügel beschnitten.
    canvas.save();
    canvas.clipPath(hill);
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.06);
    for (var x = -w; x < w * 2; x += 160) {
      canvas.drawPath(
        Path()
          ..moveTo(x, h)
          ..lineTo(x + 80, h)
          ..lineTo(x + 80 + 240, h * 0.6)
          ..lineTo(x + 240, h * 0.6)
          ..close(),
        stripe,
      );
    }
    canvas.restore();
    // Helle Kante oben, damit sich der Hügel vom Bären abhebt.
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.80)
        ..quadraticBezierTo(w * 0.5, h * 0.66, w, h * 0.80),
      Paint()
        ..color = _lime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
  }

  @override
  bool shouldRepaint(_HillPainter old) => false;
}
