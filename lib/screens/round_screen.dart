import 'dart:async';

import 'package:flutter/material.dart';

import '../models/geo_point.dart';
import '../models/green.dart';
import '../models/hole_score.dart';
import '../models/penalty.dart';
import '../models/round.dart';
import '../models/settings.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/pfiff.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/square_button.dart';

/// Bildschirm "Runde erfassen", Ansicht Scorecard.
///
/// Ein StatefulWidget, weil sich hier Daten ändern (Schläge, aktuelles Loch).
/// Die Daten selbst liegen in der State-Klasse darunter.
class RoundScreen extends StatefulWidget {
  const RoundScreen({
    super.key,
    required this.round,
    required this.onFinish,
    required this.onPause,
    required this.onChanged,
    this.initialHoleIndex = 0,
    this.distanceUnit = DistanceUnit.meters,
    this.greens = const {},
    this.positions,
  });

  /// Die Runde zu Beginn (neu oder pausiert).
  final Round round;

  /// Auf welchem Loch es losgeht (> 0 beim Fortsetzen).
  final int initialHoleIndex;

  /// Meter oder Yards für die Länge des Lochs.
  final DistanceUnit distanceUnit;

  /// Grüns pro Lochnummer (aus OSM). Leer = keine Distanzanzeige.
  final Map<int, Green> greens;

  /// Laufende GPS-Positionen. null = kein Standort (nicht erlaubt).
  final Stream<GeoPoint>? positions;

  /// Wird nach dem letzten Loch mit der fertigen Runde aufgerufen.
  final ValueChanged<Round> onFinish;

  /// Wird beim Pausieren (× oder Zurück-Geste) mit dem aktuellen Stand
  /// aufgerufen, damit die Runde später fortgesetzt werden kann.
  final void Function(Round round, int holeIndex) onPause;

  /// Wird nach jeder Änderung aufgerufen (Schläge, Putts, Loch gewechselt).
  /// So kann die Runde laufend gespeichert werden und geht nicht verloren,
  /// wenn das Handy die App im Hintergrund beendet.
  final void Function(Round round, int holeIndex) onChanged;

  @override
  State<RoundScreen> createState() => _RoundScreenState();
}

/// Was Pfiff zum Ergebnis eines Lochs sagt: Stimmung und Satz.
(PfiffMood, String) _reaction(HoleScore hole) => switch (hole.toPar) {
  <= -2 => (PfiffMood.cheer, 'Eagle! Ich flipp aus!'),
  -1 => (PfiffMood.cheer, 'Birdie! Stark gespielt!'),
  0 => (PfiffMood.happy, 'Par. Sauber gemacht.'),
  1 => (PfiffMood.happy, 'Bogey. Passt, weiter gehts.'),
  _ => (PfiffMood.sad, 'Abhaken. Das nächste Loch wird besser.'),
};

class _RoundScreenState extends State<RoundScreen> {
  // Der Zustand ("State") dieses Bildschirms.
  late Round _round = widget.round;
  late int _holeIndex = widget.initialHoleIndex;

  /// Letzte GPS-Position, null bis die erste ankommt.
  GeoPoint? _position;

  /// Das "Abo" auf den Positions-Stream. Muss beim Schliessen des
  /// Bildschirms gekündigt werden, sonst läuft GPS im Hintergrund weiter
  /// (Akku!) und setState würde auf einem toten Bildschirm aufgerufen.
  StreamSubscription<GeoPoint>? _positionSubscription;

  @override
  void initState() {
    super.initState();
    _positionSubscription = widget.positions?.listen(
      (p) => setState(() => _position = p),
    );
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  HoleScore get _hole => _round.holes[_holeIndex];
  bool get _isLastHole => _holeIndex == _round.holes.length - 1;

  /// Ändert das aktuelle Loch. `setState` sagt Flutter: "Daten haben sich
  /// geändert, bitte build() nochmal aufrufen und neu zeichnen."
  void _updateHole(HoleScore Function(HoleScore hole) change) {
    final updated = change(_hole);
    // Gibt die Methode dasselbe Objekt zurück (z. B. "−" bei den
    // Strafschlägen, wenn es keine gibt), hat sich nichts geändert, und wir
    // müssen weder neu zeichnen noch speichern.
    if (identical(updated, _hole)) return;
    setState(() {
      _round = _round.updateHole(_holeIndex, updated);
    });
    _notifyChanged();
  }

  void _next() {
    if (_isLastHole) {
      widget.onFinish(_round);
    } else {
      setState(() => _holeIndex++);
      _notifyChanged();
    }
  }

  void _previous() {
    setState(() => _holeIndex--);
    _notifyChanged();
  }

  void _notifyChanged() => widget.onChanged(_round, _holeIndex);

  void _pause() => widget.onPause(_round, _holeIndex);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hole = _hole;
    // Ein Record lässt sich direkt in zwei Variablen zerlegen.
    final (mood, comment) = _reaction(hole);

    // PopScope fängt "Zurück" ab (Wischgeste auf iOS, Zurück-Taste auf
    // Android). canPop: false verhindert, dass der Bildschirm einfach
    // verschwindet; stattdessen pausieren wir die Runde sauber.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SquareButton(
                      label: '×',
                      semanticLabel: 'Runde pausieren',
                      size: 44,
                      onPressed: _pause,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _HoleProgress(
                        count: _round.holes.length,
                        current: _holeIndex,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Loch ${hole.number}',
                            style: text.headlineMedium,
                          ),
                          Text(
                            // Länge 0 = unbekannt (von Hand ergänztes Loch).
                            hole.lengthMeters > 0
                                ? 'Par ${hole.par} · '
                                      '${formatDistance(hole.lengthMeters, widget.distanceUnit)}'
                                : 'Par ${hole.par}',
                            style: text.labelLarge?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Pfiff kommentiert das aktuelle Ergebnis des Lochs.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 150),
                      child: SpeechBubble(
                        text: comment,
                        pointsRight: true,
                        color: AppColors.surface,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Pfiff(mood: mood, size: 64),
                  ],
                ),
                const SizedBox(height: 16),
                // Expanded + Scrollen: Auf kleinen Handys passt die Karte
                // sonst nicht zwischen Kopf und Buttons.
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if (widget.greens[hole.number] case final green?)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _GreenDistances(
                              green: green,
                              position: _position,
                              hasLocation: widget.positions != null,
                              unit: widget.distanceUnit,
                            ),
                          ),
                        AppCard(
                          child: Column(
                            children: [
                              _StrokeCounter(
                                hole: hole,
                                onMinus: () =>
                                    _updateHole((h) => h.removeStroke()),
                                onPlus: () => _updateHole((h) => h.addStroke()),
                              ),
                              const SizedBox(height: 14),
                              const Divider(
                                height: 2,
                                thickness: 2,
                                color: AppColors.surfaceMuted,
                              ),
                              const SizedBox(height: 14),
                              _CounterRow(
                                label: 'Putts',
                                value: hole.putts,
                                onMinus: () =>
                                    _updateHole((h) => h.removePutt()),
                                onPlus: () => _updateHole((h) => h.addPutt()),
                              ),
                              const SizedBox(height: 14),
                              _CounterRow(
                                label: 'Strafschläge',
                                value: hole.penaltyStrokes,
                                onMinus: () => _updateHole(
                                  (h) =>
                                      h.removePenalty(h.penalties.length - 1),
                                ),
                                onPlus: () => _updateHole(
                                  (h) => h.addPenalty(PenaltyType.other),
                                ),
                              ),
                              if (hole.hasFairway) ...[
                                const SizedBox(height: 14),
                                _FairwayPicker(
                                  selected: hole.fairway,
                                  onSelect: (f) =>
                                      _updateHole((h) => h.setFairway(f)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (_holeIndex > 0) ...[
                      FilledButton(
                        onPressed: _previous,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 58),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          backgroundColor: AppColors.surfaceMuted,
                          foregroundColor: AppColors.text,
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Zurück'),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: _next,
                        child: Text(
                          _isLastHole ? 'Runde beenden' : 'Nächstes Loch',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Balken oben: grün = gespielt, limette = aktuell, grau = noch offen.
class _HoleProgress extends StatelessWidget {
  const _HoleProgress({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: i < current
                    ? AppColors.green
                    : i == current
                    ? AppColors.lime
                    : AppColors.progressTodo,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Grosse Schlagzahl mit − und + und dem Namen (Par, Birdie, ...).
class _StrokeCounter extends StatelessWidget {
  const _StrokeCounter({
    required this.hole,
    required this.onMinus,
    required this.onPlus,
  });

  final HoleScore hole;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  Color get _color => hole.toPar < 0
      ? AppColors.green
      : hole.toPar > 1
      ? AppColors.overPar
      : AppColors.text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SquareButton(
          label: '−',
          semanticLabel: 'Schlag weniger',
          size: 76,
          onPressed: onMinus,
        ),
        Column(
          children: [
            Text(
              '${hole.strokes}',
              style: TextStyle(
                fontSize: 76,
                height: 1,
                fontWeight: FontWeight.w800,
                color: _color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hole.scoreName,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _color,
              ),
            ),
          ],
        ),
        SquareButton(
          label: '+',
          semanticLabel: 'Schlag mehr',
          size: 76,
          primary: true,
          onPressed: onPlus,
        ),
      ],
    );
  }
}

/// Eine Zeile "Bezeichnung  [−] Zahl [+]", für Putts und Strafschläge.
class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final int value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: _rowLabelStyle)),
        SquareButton(
          label: '−',
          semanticLabel: '$label weniger',
          onPressed: onMinus,
        ),
        SizedBox(
          width: 50,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
        ),
        SquareButton(
          label: '+',
          semanticLabel: '$label mehr',
          onPressed: onPlus,
        ),
      ],
    );
  }
}

/// Auswahl Links / Getroffen / Rechts.
class _FairwayPicker extends StatelessWidget {
  const _FairwayPicker({required this.selected, required this.onSelect});

  final Fairway? selected;
  final ValueChanged<Fairway> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Text('Fairway', style: _rowLabelStyle)),
        for (final option in Fairway.values) ...[
          const SizedBox(width: 6),
          FilledButton(
            onPressed: () => onSelect(option),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              backgroundColor: option != selected
                  ? AppColors.surfaceMuted
                  : option == Fairway.hit
                  ? AppColors.green
                  : AppColors.text,
              foregroundColor: option == selected
                  ? Colors.white
                  : AppColors.text,
            ),
            child: Text(option.label),
          ),
        ],
      ],
    );
  }
}

/// Dunkelgrüne Karte: Distanz zu Grünanfang, Mitte und Grünende.
class _GreenDistances extends StatelessWidget {
  const _GreenDistances({
    required this.green,
    required this.position,
    required this.hasLocation,
    required this.unit,
  });

  final Green green;
  final GeoPoint? position;

  /// false = Standort nicht erlaubt.
  final bool hasLocation;
  final DistanceUnit unit;

  /// Weiter weg als das ist man sicher nicht auf diesem Loch.
  static const _maxMeters = 1000;

  @override
  Widget build(BuildContext context) {
    final position = this.position;
    final distances = position == null ? null : green.distancesFrom(position);
    final message = switch ((hasLocation, distances)) {
      (false, _) => 'Standort nicht freigegeben',
      (true, null) => 'Suche GPS …',
      (true, final d?) when d.center > _maxMeters => 'Zu weit weg vom Grün',
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.greenDark, AppColors.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: message != null
          ? Row(
              children: [
                const Icon(Icons.flag_rounded, color: AppColors.lime),
                const SizedBox(width: 10),
                Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _GreenValue(
                  label: 'Vorne',
                  meters: distances!.front,
                  unit: unit,
                ),
                _GreenValue(
                  label: 'Mitte',
                  meters: distances.center,
                  unit: unit,
                  big: true,
                ),
                _GreenValue(
                  label: 'Hinten',
                  meters: distances.back,
                  unit: unit,
                ),
              ],
            ),
    );
  }
}

class _GreenValue extends StatelessWidget {
  const _GreenValue({
    required this.label,
    required this.meters,
    required this.unit,
    this.big = false,
  });

  final String label;
  final int? meters;
  final DistanceUnit unit;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final value = meters == null ? '–' : '${convertDistance(meters!, unit)}';
    return Expanded(
      // Ein Label für Bildschirmleser: "Mitte: 142 Meter".
      child: Semantics(
        container: true,
        label:
            '$label: $value ${unit == DistanceUnit.meters ? 'Meter' : 'Yards'}',
        excludeSemantics: true,
        child: Column(
          children: [
            Text.rich(
              TextSpan(
                text: value,
                children: [
                  TextSpan(
                    text: ' ${unit.label}',
                    style: TextStyle(fontSize: big ? 16 : 12),
                  ),
                ],
              ),
              style: TextStyle(
                color: big ? AppColors.lime : Colors.white,
                fontSize: big ? 38 : 22,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _rowLabelStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
