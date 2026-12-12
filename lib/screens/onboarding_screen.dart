import 'dart:async';

import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/pfiff.dart';
import '../widgets/speech_bubble.dart';

/// Onboarding beim ersten Start: Begrüssung, Name und Handicap, Kurzanleitung.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  /// Wird mit dem eingegebenen Profil aufgerufen, wenn man "Zur App" tippt.
  final ValueChanged<Profile> onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 3;

  int _page = 0;

  /// Ein TextEditingController hält den Text eines Eingabefelds.
  /// Er muss in dispose() wieder freigegeben werden.
  final _name = TextEditingController();

  /// Startwert in der Mitte des Bereichs, damit man schnell überall hinkommt.
  double _handicap = 36.0;
  bool _noHandicap = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _next() {
    // Tastatur schliessen, falls sie noch offen ist.
    FocusScope.of(context).unfocus();
    if (_page < _pageCount - 1) {
      setState(() => _page++);
    } else {
      widget.onDone(
        Profile(name: _name.text, handicap: _noHandicap ? null : _handicap),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = switch (_page) {
      0 => 'Los gehts',
      1 => 'Weiter',
      _ => 'Zur App',
    };

    // Zurück-Geste/Taste: zur vorherigen Seite statt die App zu schliessen.
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _page--);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Dots(count: _pageCount, current: _page),
                Expanded(
                  // AnimatedSwitcher blendet beim Seitenwechsel über.
                  // Der Key sagt ihm, dass es ein anderes Kind ist.
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: SingleChildScrollView(
                      key: ValueKey(_page),
                      padding: const EdgeInsets.only(top: 32),
                      child: switch (_page) {
                        0 => const _WelcomePage(),
                        1 => _ProfilePage(
                          name: _name,
                          handicap: _handicap,
                          noHandicap: _noHandicap,
                          // Rechnet mit dem aktuellen _handicap im State,
                          // nicht mit dem Wert vom letzten Zeichnen. Sonst
                          // gingen schnelle Schritte vor dem nächsten
                          // Neuzeichnen verloren.
                          onHandicapStep: (tenths) => setState(
                            () => _handicap = Profile.stepHandicap(
                              _handicap,
                              tenths,
                            ),
                          ),
                          onNoHandicapChanged: (v) =>
                              setState(() => _noHandicap = v),
                        ),
                        _ => const _HowToPage(),
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _next, child: Text(label)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fortschrittspunkte oben: aktueller Punkt breit und grün.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Schritt ${current + 1} von $count',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            // AnimatedContainer animiert Grösse und Farbe von selbst,
            // sobald sich die Werte ändern.
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == current ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= current ? AppColors.green : AppColors.progressTodo,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Pfiff(mood: PfiffMood.wave, size: 190),
        const SizedBox(height: 16),
        Text(
          'Hoi, ich bin Pfiff!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        const Text(
          'Ich zähle deine Schläge, merke mir deine Runden '
          'und feiere jeden Birdie mit dir.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 17,
            height: 1.4,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({
    required this.name,
    required this.handicap,
    required this.noHandicap,
    required this.onHandicapStep,
    required this.onNoHandicapChanged,
  });

  final TextEditingController name;
  final double handicap;
  final bool noHandicap;

  /// Handicap um so viele Zehntel ändern (negativ = weniger).
  final ValueChanged<int> onHandicapStep;
  final ValueChanged<bool> onNoHandicapChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Pfiff(size: 72),
            SizedBox(width: 10),
            Expanded(
              child: SpeechBubble(
                text: 'Wie heisst du und wo stehst du?',
                color: AppColors.surface,
                fontSize: 17,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        TextField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Dein Name (freiwillig)',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Dein Handicap',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            children: [
              if (!noHandicap) ...[
                Row(
                  children: [
                    _HoldButton(
                      symbol: '−',
                      semanticLabel: 'Handicap weniger',
                      onStep: (tenths) => onHandicapStep(-tenths),
                    ),
                    Expanded(
                      child: Text(
                        handicap.toStringAsFixed(1),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _HoldButton(
                      symbol: '+',
                      semanticLabel: 'Handicap mehr',
                      onStep: onHandicapStep,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gedrückt halten für grosse Schritte.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                const SizedBox(height: 8),
              ],
              // Eigenes Material: Sonst wäre der Tipp-Effekt hinter der
              // weissen Karte versteckt (wie beim InkWell der Runden-Zeile).
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Noch kein Handicap',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  value: noHandicap,
                  onChanged: onNoHandicapChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// −/+ Knopf: Tippen = ein Zehntel. Gedrückt halten = läuft weiter,
/// nach etwa einer Sekunde in ganzen Schritten (10 Zehntel).
class _HoldButton extends StatefulWidget {
  const _HoldButton({
    required this.symbol,
    required this.semanticLabel,
    required this.onStep,
  });

  final String symbol;
  final String semanticLabel;

  /// Bekommt die Schrittweite in Zehnteln (1 oder 10).
  final ValueChanged<int> onStep;

  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  Timer? _timer;
  int _ticks = 0;

  void _start() {
    _ticks = 0;
    // Timer.periodic ruft die Funktion alle 80 ms auf, bis cancel().
    _timer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      _ticks++;
      widget.onStep(_ticks > 12 ? 10 : 1);
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    // Wichtig: Läuft der Timer noch, wenn das Widget verschwindet,
    // würde er weiter feuern und auf ein totes Widget zugreifen.
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      // GestureDetector statt Button: Er meldet Beginn und Ende des
      // langen Drückens getrennt, ein normaler Button kann das nicht.
      child: GestureDetector(
        onTap: () => widget.onStep(1),
        onLongPressStart: (_) => _start(),
        onLongPressEnd: (_) => _stop(),
        onLongPressCancel: _stop,
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.greenTint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            widget.symbol,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.greenDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _HowToPage extends StatelessWidget {
  const _HowToPage();

  static const _steps = [
    ('Loch für Loch erfassen', 'Schläge, Putts und Fairway mit zwei Taps.'),
    ('XP sammeln', 'Jedes Loch bringt Punkte, Pars und Birdies mehr.'),
    ('Abzeichen freischalten', 'Für Meilensteine wie den ersten Birdie.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('So läufts', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 20),
        // indexed liefert (Index, Element) als Record.
        for (final (i, (title, text)) in _steps.indexed) ...[
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.lime,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        text,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
