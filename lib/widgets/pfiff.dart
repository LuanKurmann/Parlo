import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Stimmungen des Maskottchens.
enum PfiffMood {
  /// Ruhig und zufrieden (Standard).
  happy,

  /// Winkt mit dem rechten Arm.
  wave,

  /// Springt mit beiden Armen in der Luft (Birdie, Runde geschafft).
  cheer,

  /// Lässt die Arme hängen und schwankt (schlechtes Loch).
  sad,

  /// Hand am Kinn, eine Augenbraue hoch.
  think,

  /// Schläft, mit schwebenden "z".
  sleep,
}

/// Pfiff, das Maskottchen: ein Bär mit grüner Golfmütze.
///
/// Komplett im Code gezeichnet ([CustomPainter]) und animiert ([Ticker]).
/// Die Schnittstelle ist bewusst klein (`mood`, `size`): Wird Pfiff später
/// z. B. mit Rive gestaltet, ändert sich nur das Innere dieses Widgets.
class Pfiff extends StatefulWidget {
  const Pfiff({super.key, this.mood = PfiffMood.happy, this.size = 120});

  final PfiffMood mood;

  /// Breite in logischen Pixeln; die Höhe ist 5 % grösser.
  final double size;

  /// Schaltet alle Pfiff-Animationen ab. Tests setzen das auf false
  /// (siehe test/flutter_test_config.dart), weil eine endlose Animation
  /// `pumpAndSettle` nie fertig werden liesse.
  static bool animationsEnabled = true;

  @override
  State<Pfiff> createState() => _PfiffState();
}

class _PfiffState extends State<Pfiff> with SingleTickerProviderStateMixin {
  static const _moodChange = Duration(milliseconds: 380);
  static const _blinkLength = Duration(milliseconds: 160);

  /// Ein Ticker ruft [_onTick] bei jedem Bild auf (meist 60 oder 120 mal
  /// pro Sekunde) und meldet, wie viel Zeit seit dem Start vergangen ist.
  late final Ticker _ticker = createTicker(_onTick);

  /// Das aktuelle Bild. Der Painter hört direkt darauf: Ändert sich der
  /// Wert, wird nur neu gezeichnet, ohne dass `build` erneut läuft.
  late final ValueNotifier<_Frame> _frame = ValueNotifier(
    _Frame(_Pose.of(widget.mood), 0, 1),
  );

  final _random = math.Random();

  late _Pose _from = _Pose.of(widget.mood);
  late _Pose _to = _from;
  Duration _now = Duration.zero;
  Duration _moodChangedAt = Duration.zero;
  Duration _nextBlink = const Duration(seconds: 2);
  Duration? _blinkStart;

  bool _animate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // "Bewegung reduzieren" (iPhone-Einstellungen) respektieren.
    _animate =
        Pfiff.animationsEnabled && !MediaQuery.disableAnimationsOf(context);
    if (_animate && !_ticker.isActive) {
      _ticker.start();
    } else if (!_animate && _ticker.isActive) {
      _ticker.stop();
      _frame.value = _Frame(_to, 0, 1);
    }
  }

  @override
  void didUpdateWidget(Pfiff old) {
    super.didUpdateWidget(old);
    if (old.mood == widget.mood) return;
    // Von der Pose, die gerade zu sehen ist, sanft zur neuen wechseln.
    _from = _frame.value.pose;
    _to = _Pose.of(widget.mood);
    _moodChangedAt = _now;
    if (!_animate) _frame.value = _Frame(_to, 0, 1);
  }

  void _onTick(Duration elapsed) {
    _now = elapsed;

    // Stimmungswechsel: 0.0 -> 1.0 über _moodChange, mit weicher Kurve.
    final change =
        (_now - _moodChangedAt).inMicroseconds / _moodChange.inMicroseconds;
    final pose = change >= 1
        ? _to
        : _Pose.lerp(_from, _to, Curves.easeInOutCubic.transform(change));

    _frame.value = _Frame(pose, _now.inMicroseconds / 1e6, _blink());
  }

  /// Augen-Öffnung 0.0 (zu) bis 1.0 (offen). Blinzelt in zufälligen
  /// Abständen, manchmal zweimal hintereinander, wie echte Augen.
  double _blink() {
    final start = _blinkStart;
    if (start == null) {
      if (_now >= _nextBlink) _blinkStart = _now;
      return 1;
    }
    final p = (_now - start).inMicroseconds / _blinkLength.inMicroseconds;
    if (p >= 1) {
      _blinkStart = null;
      final pause = _random.nextDouble() < 0.18
          ? 180 // Doppel-Blinzeln
          : 2200 + _random.nextInt(3200);
      _nextBlink = _now + Duration(milliseconds: pause);
      return 1;
    }
    return 1 - math.sin(math.pi * p) * 0.92;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rein dekorativ: für Screenreader ausgeblendet.
    return ExcludeSemantics(
      // RepaintBoundary: Pfiff wird oft neu gezeichnet. So zeichnet Flutter
      // nur ihn neu und nicht den ganzen Bildschirm drumherum.
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size * 1.05,
          child: CustomPaint(painter: _PfiffPainter(_frame)),
        ),
      ),
    );
  }
}

/// Alles, was eine Stimmung ausmacht, als Zahlen. Weil es nur Zahlen sind,
/// lassen sich zwei Posen mischen ([lerp]) – das ergibt die fliessenden
/// Übergänge zwischen Stimmungen.
class _Pose {
  const _Pose({
    this.leftArm = 0.25,
    this.rightArm = 0.25,
    this.leftWave = 0,
    this.rightWave = 0,
    this.bounce = 0,
    this.breathe = 0.03,
    this.sway = 0,
    this.eyesOpen = 1,
    this.happyEyes = 0,
    this.smile = 0.6,
    this.mouthOpen = 0,
    this.browSad = 0,
    this.browThink = 0,
    this.blush = 0.5,
    this.zzz = 0,
  });

  factory _Pose.of(PfiffMood mood) => switch (mood) {
    PfiffMood.happy => const _Pose(),
    PfiffMood.wave => const _Pose(rightArm: 2.45, rightWave: 0.38, smile: 0.8),
    PfiffMood.cheer => const _Pose(
      leftArm: 2.6,
      rightArm: 2.6,
      leftWave: 0.22,
      rightWave: 0.22,
      bounce: 10,
      happyEyes: 1,
      smile: 1,
      mouthOpen: 1,
      blush: 0.85,
    ),
    PfiffMood.sad => const _Pose(
      leftArm: 0.05,
      rightArm: 0.05,
      sway: 0.035,
      smile: -0.7,
      browSad: 1,
      blush: 0.2,
    ),
    PfiffMood.think => const _Pose(rightArm: -2.35, smile: 0.1, browThink: 1),
    PfiffMood.sleep => const _Pose(
      breathe: 0.045,
      eyesOpen: 0,
      smile: 0.2,
      blush: 0.35,
      zzz: 1,
    ),
  };

  /// Arm-Winkel in Bogenmass: 0 = hängt nach unten, positiv = nach aussen
  /// und oben, negativ = nach innen (z. B. Hand ans Kinn).
  final double leftArm, rightArm;

  /// Wie weit der Arm hin und her schwingt (Winken).
  final double leftWave, rightWave;

  /// Sprunghöhe in Pixeln (bei 200 px Breite).
  final double bounce;

  /// Wie stark der Bauch beim Atmen wächst (0.03 = 3 %).
  final double breathe;

  /// Hin-und-her-Schwanken in Bogenmass.
  final double sway;

  final double eyesOpen, happyEyes;

  /// -1 = traurig, 0 = neutral, 1 = breites Lächeln.
  final double smile;
  final double mouthOpen;
  final double browSad, browThink;
  final double blush;
  final double zzz;

  static _Pose lerp(_Pose a, _Pose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return _Pose(
      leftArm: l(a.leftArm, b.leftArm),
      rightArm: l(a.rightArm, b.rightArm),
      leftWave: l(a.leftWave, b.leftWave),
      rightWave: l(a.rightWave, b.rightWave),
      bounce: l(a.bounce, b.bounce),
      breathe: l(a.breathe, b.breathe),
      sway: l(a.sway, b.sway),
      eyesOpen: l(a.eyesOpen, b.eyesOpen),
      happyEyes: l(a.happyEyes, b.happyEyes),
      smile: l(a.smile, b.smile),
      mouthOpen: l(a.mouthOpen, b.mouthOpen),
      browSad: l(a.browSad, b.browSad),
      browThink: l(a.browThink, b.browThink),
      blush: l(a.blush, b.blush),
      zzz: l(a.zzz, b.zzz),
    );
  }
}

/// Ein Bild der Animation: Pose, Zeit in Sekunden, Augen-Öffnung.
class _Frame {
  const _Frame(this.pose, this.t, this.blink);

  final _Pose pose;
  final double t;
  final double blink;
}

class _PfiffPainter extends CustomPainter {
  // `repaint`: Der Painter zeichnet neu, sobald sich _frame ändert.
  _PfiffPainter(this.frame) : super(repaint: frame);

  final ValueNotifier<_Frame> frame;

  // Farben des Bären.
  static const _furLight = Color(0xFFCB9A6C);
  static const _furDark = Color(0xFFA7744B);
  static const _limb = Color(0xFF8A5E3C);
  static const _cream = Color(0xFFF6E6CC);
  static const _ink = Color(0xFF1E1711);
  static const _capLight = Color(0xFF1C9C4E);
  static const _capDark = Color(0xFF0B5D2E);
  static const _lime = Color(0xFFC6F26B);

  static const _tau = 2 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame.value;
    final p = f.pose;
    final t = f.t;

    // Gezeichnet wird immer in einem 200 × 210 grossen Raster,
    // scale() passt das an die gewünschte Grösse an.
    canvas.save();
    canvas.scale(size.width / 200);

    // Bewegungen aus der Zeit berechnen. sin() schwingt weich zwischen
    // -1 und 1 hin und her; die Zahl dahinter ist die Dauer einer Schwingung.
    final hop = (math.sin(math.pi * t / 0.55)).abs(); // 0 = Boden, 1 = oben
    final lift = p.bounce * hop;
    // Stauchen am Boden, Strecken in der Luft ("squash and stretch").
    final stretch = 1 + (p.bounce / 10) * (-0.05 + 0.08 * hop);
    final breathe = 1 + p.breathe * (0.5 + 0.5 * math.sin(_tau * t / 3.0));
    final sway = p.sway * math.sin(_tau * t / 3.2);

    _shadow(canvas, lift);

    canvas.save();
    // Um den Fusspunkt (100, 200) drehen und strecken.
    canvas.translate(100, 200 - lift);
    canvas.rotate(sway);
    canvas.scale(1, stretch * breathe);
    canvas.translate(-100, -200);

    _tail(canvas, 0.22 * math.sin(_tau * t / 2.2));
    _feet(canvas);
    _body(canvas);
    final wave = math.sin(_tau * t / 1.1);
    _arm(canvas, const Offset(58, 126), -1, p.leftArm + p.leftWave * wave);
    _arm(canvas, const Offset(142, 126), 1, p.rightArm + p.rightWave * wave);
    _head(canvas, p);
    _face(canvas, p, f.blink);
    _cap(canvas);
    _brows(canvas, p); // nach der Mütze, damit der Schirm sie nicht verdeckt
    canvas.restore();

    if (p.zzz > 0.01) _zzz(canvas, t, p.zzz);
    canvas.restore();
  }

  void _shadow(Canvas canvas, double lift) {
    final shrink = 1 - lift / 40;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(100, 203),
        width: 104 * shrink,
        height: 12 * shrink,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.13 * shrink),
    );
  }

  void _tail(Canvas canvas, double angle) {
    canvas.save();
    canvas.translate(146, 182);
    canvas.rotate(-0.5 + angle);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(14, 0), width: 44, height: 22),
      Paint()..color = _limb,
    );
    canvas.restore();
  }

  void _feet(Canvas canvas) {
    final paint = Paint()..color = _limb;
    for (final x in [74.0, 126.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 196), width: 40, height: 18),
        paint,
      );
    }
  }

  void _body(Canvas canvas) {
    final body = Path()
      ..moveTo(100, 88)
      ..cubicTo(144, 88, 162, 130, 157, 163)
      ..cubicTo(153, 189, 130, 199, 100, 199)
      ..cubicTo(70, 199, 47, 189, 43, 163)
      ..cubicTo(38, 130, 56, 88, 100, 88)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(100, 88),
          const Offset(100, 199),
          [_furLight, _furDark],
        ),
    );
    // Bauch mit leichtem Verlauf.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 160), width: 70, height: 68),
      Paint()
        ..shader = ui.Gradient.radial(const Offset(96, 150), 40, [
          const Color(0xFFFBF1DE),
          _cream,
        ]),
    );
  }

  /// Arm als dicke, abgerundete Linie. [side]: -1 links, 1 rechts.
  void _arm(Canvas canvas, Offset shoulder, double side, double angle) {
    const length = 36.0;
    final end =
        shoulder + Offset(side * math.sin(angle), math.cos(angle)) * length;
    canvas.drawLine(
      shoulder,
      end,
      Paint()
        ..color = _limb
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.round,
    );
  }

  void _head(Canvas canvas, _Pose p) {
    final ear = Paint()..color = _limb;
    final earInner = Paint()..color = const Color(0xFFD9A07E);
    for (final x in [48.0, 152.0]) {
      canvas.drawCircle(Offset(x, 46), 14, ear);
      canvas.drawCircle(Offset(x, 46), 6.5, earInner);
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 70), width: 112, height: 96),
      Paint()
        ..shader = ui.Gradient.radial(const Offset(84, 52), 80, [
          _furLight,
          _furDark,
        ]),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 91), width: 76, height: 50),
      Paint()..color = _cream,
    );
    final blush = Paint()
      ..color = const Color(0xFFF0957A).withValues(alpha: p.blush);
    for (final x in [58.0, 142.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 90), width: 18, height: 11),
        blush,
      );
    }
  }

  void _face(Canvas canvas, _Pose p, double blink) {
    final ink = Paint()..color = _ink;
    final line = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    // Augen: offen, dazwischen geschlossen (Schlaf) oder fröhlich (^ ^).
    final open = p.eyesOpen * (1 - p.happyEyes);
    for (final x in [78.0, 122.0]) {
      final scaleY = open * blink;
      if (scaleY > 0.12) {
        canvas.save();
        canvas.translate(x, 72);
        canvas.scale(1, scaleY);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 16, height: 19),
          ink,
        );
        // Glanzlichter machen die Augen lebendig.
        canvas.drawCircle(
          const Offset(3, -4),
          3.2,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          const Offset(-3, 4),
          1.5,
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
        canvas.restore();
      } else if (p.happyEyes < 0.95) {
        // Geschlossen: Bogen nach unten (Schlaf/Blinzeln). Wird
        // ausgeblendet, je mehr die fröhlichen Augen (^ ^) übernehmen.
        canvas.drawPath(
          Path()
            ..moveTo(x - 9, 71)
            ..quadraticBezierTo(x, 79, x + 9, 71),
          Paint()
            ..color = _ink.withValues(alpha: 1 - p.happyEyes)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..strokeCap = StrokeCap.round,
        );
      }
      if (p.happyEyes > 0.05) {
        // Fröhlich zugekniffen: Bogen nach oben.
        canvas.drawPath(
          Path()
            ..moveTo(x - 9, 75)
            ..quadraticBezierTo(x, 63, x + 9, 75),
          Paint()
            ..color = _ink.withValues(alpha: p.happyEyes)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Nase mit kleinem Glanz.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 84), width: 18, height: 12),
      ink,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(97, 82), width: 6, height: 3),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );

    // Mund: Kurve, deren Mitte je nach smile nach unten oder oben geht.
    final curve = 8 * p.smile;
    if (p.mouthOpen > 0.05) {
      final open = Path()
        ..moveTo(88, 96)
        ..quadraticBezierTo(100, 99, 112, 96)
        ..quadraticBezierTo(100, 96 + 20 * p.mouthOpen, 88, 96)
        ..close();
      canvas.drawPath(open, ink);
      canvas.save();
      canvas.clipPath(open);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(100, 96 + 15 * p.mouthOpen),
          width: 14,
          height: 10,
        ),
        Paint()..color = const Color(0xFFE8746A),
      );
      canvas.restore();
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(91, 98 - curve / 4)
          ..quadraticBezierTo(100, 98 + curve, 109, 98 - curve / 4),
        line..strokeWidth = 3.5,
      );
    }
  }

  /// Augenbrauen nur, wenn die Stimmung sie zeigt.
  void _brows(Canvas canvas, _Pose p) {
    final brow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (p.browSad > 0.01) {
      // Innen höher als aussen: besorgter Blick.
      brow.color = _ink.withValues(alpha: p.browSad);
      canvas.drawLine(const Offset(68, 60), const Offset(84, 55), brow);
      canvas.drawLine(const Offset(132, 60), const Offset(116, 55), brow);
    }
    if (p.browThink > 0.01) {
      brow.color = _ink.withValues(alpha: p.browThink);
      canvas.drawLine(const Offset(114, 56), const Offset(131, 51), brow);
    }
  }

  void _cap(Canvas canvas) {
    final crown = Path()
      ..moveTo(50, 56)
      ..quadraticBezierTo(46, 8, 100, 8)
      ..quadraticBezierTo(154, 8, 150, 56)
      ..quadraticBezierTo(100, 42, 50, 56)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(70, 10),
          const Offset(130, 56),
          [_capLight, const Color(0xFF13803F)],
        ),
    );
    final brim = Path()
      ..moveTo(130, 46)
      ..quadraticBezierTo(168, 41, 186, 60)
      ..quadraticBezierTo(156, 62, 132, 54)
      ..close();
    canvas.drawPath(brim, Paint()..color = _capDark);
    canvas.drawCircle(const Offset(100, 9), 4.5, Paint()..color = _lime);
    // Logo auf der Mütze: Golfball in Limette mit kleinen Dellen.
    canvas.drawCircle(const Offset(84, 30), 8, Paint()..color = _lime);
    final dimple = Paint()..color = const Color(0xFF9CC64A);
    for (final d in const [Offset(81, 28), Offset(86, 27), Offset(84, 33)]) {
      canvas.drawCircle(d, 1.2, dimple);
    }
  }

  /// Drei "z", die nacheinander nach oben schweben und verblassen.
  void _zzz(Canvas canvas, double t, double strength) {
    for (var i = 0; i < 3; i++) {
      final phase = (t / 2.6 + i / 3) % 1;
      final painter = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontSize: 14 + 12 * phase,
            fontWeight: FontWeight.w800,
            color: _capDark.withValues(
              alpha: strength * math.sin(math.pi * phase),
            ),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(150 + 26 * phase + 4 * math.sin(_tau * phase), 34 - 40 * phase),
      );
    }
  }

  @override
  bool shouldRepaint(_PfiffPainter old) => old.frame != frame;
}
