import 'dart:async';

import 'package:flutter/material.dart';

import '../models/club_distances.dart';
import '../models/course.dart';
import '../models/course_tee.dart';
import '../models/fairway_check.dart';
import '../models/geo_point.dart';
import '../models/green.dart';
import '../models/hole_score.dart';
import '../models/penalty.dart';
import '../models/round.dart';
import '../models/settings.dart';
import '../models/shot.dart';
import '../models/tee_spot.dart';
import '../services/aerial_tiles.dart';
import '../theme/app_colors.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/hole_map.dart';
import '../widgets/hole_out_sheet.dart';
import '../widgets/hole_sheet.dart';
import '../widgets/penalty_sheet.dart';
import '../widgets/pfiff.dart';
import '../widgets/segmented_choice.dart';
import '../widgets/shot_comment.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/square_button.dart';

/// Bildschirm "Runde erfassen": Ansicht Scorecard oder (bei Plätzen aus
/// OpenStreetMap) Karte.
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
    this.course,
    this.layout,
    this.tee,
    this.onTeeLearned,
    this.clock = DateTime.now,
    this.startWithMap = false,
    this.onViewChanged,
    this.aerialTiles,
    this.startWithAerial = false,
    this.onAerialChanged,
    this.bag = Club.standard,
    this.clubDistances = const [],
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

  /// Platz und Layout aus OSM für die Karte. null = keine Karte (Demo).
  final CourseDetails? course;
  final CourseLayout? layout;

  /// Gewählter Abschlag der Runde. Kennt er seine Lage auf einem Loch,
  /// beginnt die Karte dort.
  final CourseTee? tee;

  /// Beim ersten Schlag eines Lochs stand man auf einem Abschlag: Loch
  /// und Stelle, damit die App sie sich für [tee] merken kann.
  final void Function(int hole, GeoPoint at)? onTeeLearned;

  /// Uhr, um zu sehen, wie lange man an einer Stelle steht. In Tests
  /// eine eigene, damit niemand 15 s warten muss.
  final DateTime Function() clock;

  /// Mit der Karte statt der Scorecard beginnen (später: Einstellung
  /// "Standardansicht").
  final bool startWithMap;

  /// Wechsel zwischen Scorecard (false) und Karte (true), damit die App
  /// sich die Ansicht für das nächste Mal merken kann.
  final ValueChanged<bool>? onViewChanged;

  /// Luftbild-Kacheln für die Karte. null = kein Luftbild.
  final AerialTiles? aerialTiles;

  /// Mit dem Luftbild beginnen; Wechsel meldet [onAerialChanged].
  final bool startWithAerial;
  final ValueChanged<bool>? onAerialChanged;

  /// Schläger zur Auswahl auf der Karte.
  final List<Club> bag;

  /// Typische Distanzen für den Schlägervorschlag. Leer = Standardwerte.
  final List<ClubDistance> clubDistances;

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
  // Unterwegs ist der Zählerstand noch kein Ergebnis.
  _ when hole.inPlay => (PfiffMood.happy, 'Ich zähle mit. Weiter gehts!'),
  _ when hole.strokes == 1 && !hole.pickedUp => (
    PfiffMood.cheer,
    'Hole-in-one! Unglaublich!',
  ),
  <= -3 => (PfiffMood.cheer, 'Albatros! Das sieht man selten.'),
  -2 => (PfiffMood.cheer, 'Eagle! Ich flipp aus!'),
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
      (p) => setState(() {
        _position = p;
        _noteTee(p);
      }),
    );
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _bubbleTimer?.cancel();
    super.dispose();
  }

  /// Pfiffs kurzer Kommentar auf der Karte, null = keiner.
  (PfiffMood, String)? _bubble;

  /// Blendet [_bubble] nach ein paar Sekunden wieder aus.
  Timer? _bubbleTimer;

  /// Pfiff sagt etwas und verschwindet nach 4 Sekunden. Ein neuer
  /// Kommentar ersetzt den alten (und startet die Zeit neu).
  void _say(
    (PfiffMood, String) bubble, {
    Duration duration = const Duration(seconds: 4),
  }) {
    _bubbleTimer?.cancel();
    setState(() => _bubble = bubble);
    _bubbleTimer = Timer(duration, _hush);
  }

  void _hush() {
    _bubbleTimer?.cancel();
    if (mounted && _bubble != null) setState(() => _bubble = null);
  }

  /// Karte statt Scorecard? Gilt für alle Löcher, bis man umschaltet.
  late bool _showMap = widget.startWithMap;

  /// Luftbild statt gezeichneter Karte.
  late bool _aerial = widget.startWithAerial;

  /// Angetipptes Ziel auf der Karte (gilt nur fürs aktuelle Loch).
  GeoPoint? _target;

  /// Gewählter Schläger für den nächsten Schlag.
  Club? _club;

  /// Wurde im Auswahlblatt etwas gewählt (auch bewusst „Ohne“)? Sonst
  /// zeigt die Kachel nur den Vorschlag, und der wird nicht gespeichert.
  bool _clubPicked = false;

  /// Den Tipp „Schläger wählen“ gibt Pfiff nur einmal pro Runde.
  bool _clubTipGiven = false;

  /// Nach einer Strafe auf der Karte: Wo wird gedroppt? null = kein Drop
  /// offen.
  PenaltyType? _dropFor;

  HoleScore get _hole => _round.holes[_holeIndex];

  /// Das OSM-Loch zum aktuellen Loch, falls es eine Spiellinie hat.
  /// Die Linie beginnt dort, wo man wirklich abgeschlagen hat (erster
  /// Schlag), sonst an der Lage des gewählten Abschlags, sonst wie in OSM.
  CourseHole? get _mapHole {
    final hole = widget.layout?.hole(_hole.number);
    if (hole == null || !hole.hasLine) return null;
    final start = _hole.shots.isNotEmpty
        ? _hole.shots.first.from
        : widget.tee?.positions[_hole.number];
    return start == null ? hole : hole.startingAt(start);
  }

  /// Beobachtet auf diesem Loch (vor dem ersten Schlag), auf welchem
  /// Abschlag man steht. Er wird beim ersten Schlag dessen Startpunkt.
  TeeWatch? _teeWatch;

  /// GPS-Position [p] an die Abschlag-Beobachtung geben. Geht man weg,
  /// bleibt der Abschlag gemerkt: Den Schlag erfasst man ja meist erst
  /// beim Ball.
  void _noteTee(GeoPoint p) {
    final layout = widget.layout, course = widget.course;
    final hole = layout?.hole(_hole.number);
    if (layout == null || course == null || hole == null) return;
    if (_hole.shots.isNotEmpty) return;
    final watch = _teeWatch ??= TeeWatch(
      hole: hole,
      holes: layout.holes,
      features: course.features,
    );
    watch.add(p, widget.clock());
  }

  /// Vor dem ersten Schlag: der Abschlag, auf dem man stand (falls
  /// bekannt). Danach null.
  GeoPoint? _teeNow() =>
      _hole.shots.isEmpty ? _teeWatch?.spot(widget.clock()) : null;

  /// Nach dem ersten Schlag: Stand man auf einem Abschlag ([teeAt]),
  /// melden.
  void _reportTee(GeoPoint? teeAt) {
    if (teeAt == null || _hole.shots.length != 1) return;
    widget.onTeeLearned?.call(_hole.number, teeAt);
  }

  /// Gibt es überhaupt eine Karte (mindestens ein Loch mit Linie)?
  bool get _hasMap =>
      widget.course != null &&
      (widget.layout?.holes.any((h) => h.hasLine) ?? false);
  bool get _isLastHole => _holeIndex == _round.holes.length - 1;

  /// Blatt "Strafschlag": Art wählen oder Strafen auf dem Loch entfernen.
  /// Auf der Karte (Ball nicht auf dem Grün) geht es danach zum Drop.
  Future<void> _choosePenalty() async {
    final type = await showPenaltySheet(
      context,
      penalties: _hole.penalties,
      onRemove: (index) => _updateHole((h) => h.removePenalty(index)),
    );
    // Nach dem await kann der Bildschirm schon weg sein (z. B. Runde
    // beendet); dann nicht mehr setState aufrufen.
    if (type == null || !mounted) return;
    final before = _hole;
    _updateHole((h) => h.addPenalty(type));
    // Nicht hinzugefügt (Maximum erreicht): auch kein Drop.
    if (identical(before, _hole)) return;
    final onGreen = _hole.lastShot?.onGreen ?? false;
    if (type.movesBall && _showMap && _mapHole != null && !onGreen) {
      setState(() {
        _dropFor = type;
        _target = null;
      });
    }
  }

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

  /// Vor dem Verlassen eines Lochs: Liegt der Ball laut Karte noch nicht
  /// auf dem Grün, nachfragen (Schläge nachtragen oder aufgehoben).
  /// false = abgebrochen, auf dem Loch bleiben.
  Future<bool> _finishHole() async {
    if (!_hole.inPlay) return true;
    final done = await showHoleOutSheet(context, _hole);
    if (done == null || !mounted) return false;
    _updateHole((_) => done);
    return true;
  }

  Future<void> _next() async {
    if (!await _finishHole()) return;
    if (_isLastHole) {
      widget.onFinish(_round);
    } else {
      setState(() => _changeHole(_holeIndex + 1));
      _notifyChanged();
    }
  }

  Future<void> _previous() async {
    if (!await _finishHole()) return;
    setState(() => _changeHole(_holeIndex - 1));
    _notifyChanged();
  }

  /// Anderes Loch: Die gemerkte Abschlag-Stelle gilt nicht mehr. Steht
  /// man schon dort, wird sie mit der nächsten Position neu erkannt.
  void _changeHole(int index) {
    _holeIndex = index;
    _teeWatch = null;
    if (_position case final p?) _noteTee(p);
    _resetMapInput();
  }

  /// Neues Loch: kein Ziel, kein Schläger, kein Kommentar.
  void _resetMapInput() {
    _target = null;
    _club = null;
    _clubPicked = false;
    _dropFor = null;
    _bubbleTimer?.cancel();
    _bubble = null;
  }

  /// Schlag erfassen: vom Ball bis [to] (Ziel oder GPS-Position).
  void _recordShot(CourseHole mapHole, GeoPoint to) {
    final green = widget.greens[mapHole.number];
    final teeAt = _teeNow();
    final shot = Shot(
      from: teeAt ?? ballPosition(mapHole, _hole.shots),
      to: to,
      club: _club,
      onGreen: green?.contains(to) ?? false,
    );
    // Erster Schlag (Abschlag): Fairway aus den OSM-Flächen ablesen.
    // Unbekannt (null) lässt die Eingabe, wie sie ist.
    final course = widget.course;
    final fairway = _hole.shots.isEmpty && course != null
        ? fairwayFor(mapHole, to, course.features)
        : null;
    _updateHole((h) {
      final withShot = h.addShot(shot);
      return fairway == null ? withShot : withShot.setFairway(fairway);
    });
    _reportTee(teeAt);
    // Nur der Vorschlag, nichts gewählt: Der Schlag zählt nicht für die
    // eigenen Schlägerdistanzen. Einmal pro Runde sagt Pfiff das.
    final tip = !_clubPicked && !_clubTipGiven;
    setState(_resetMapInput);
    final (mood, comment) = shotComment(
      _hole,
      unit: widget.distanceUnit,
      fairway: fairway,
    );
    if (tip) {
      _clubTipGiven = true;
      _say((
        mood,
        '$comment Tipp: Wähl den Schläger vor dem Schlag, '
            'dann lerne ich deine Distanzen.',
      ), duration: const Duration(seconds: 8));
    } else {
      _say((mood, comment));
    }
  }

  /// Schlag mit Strafe erfassen: Der Schlag in die Strafe zählt, weiter
  /// geht es bei [to] (Drop). [back]: von der alten Stelle, [to] ist dann
  /// die Ballposition.
  void _drop(
    CourseHole mapHole,
    PenaltyType type,
    GeoPoint to, {
    bool back = false,
  }) {
    final teeAt = _teeNow();
    // Aus oder verloren und hier gedroppt: Platzregel E-5, die Strafe von
    // eben (+1) wird zu +2.
    final counted = !back && type.dropCostsTwo
        ? PenaltyType.outOfBoundsDrop
        : type;
    final shot = Shot(
      from: teeAt ?? ballPosition(mapHole, _hole.shots),
      to: to,
      drop: counted,
      back: back,
    );
    // Abschlag in die Strafe: Das Fairway wurde sicher nicht getroffen.
    final fromTee = _hole.shots.isEmpty;
    _updateHole((h) {
      final penalized = counted == type
          ? h
          : h.removePenalty(h.penalties.lastIndexOf(type)).addPenalty(counted);
      final withShot = penalized.addShot(shot);
      return fromTee ? withShot.clearFairway() : withShot;
    });
    _reportTee(teeAt);
    setState(_resetMapInput);
    final left = formatDistance(
      to.distanceTo(mapHole.green),
      widget.distanceUnit,
    );
    _say((
      PfiffMood.think,
      back
          ? 'Schlag und Strafe gezählt. Nochmals von hier, noch $left. '
                'Du schaffst das!'
          : counted != type
          ? 'Schlag und zwei Strafschläge gezählt. Noch $left bis zum Grün.'
          : 'Schlag und Strafe gezählt. Noch $left bis zum Grün.',
    ));
  }

  /// Schläger wählen in einem Bottom Sheet (Blatt von unten).
  Future<void> _pickClub(Club? suggestion) async {
    final picked = await showModalBottomSheet<(Club?,)>(
      context: context,
      showDragHandle: true,
      builder: (context) => _ClubSheet(
        clubs: widget.bag,
        selected: _club,
        suggestion: suggestion,
      ),
    );
    // Ein Record (Club?,) unterscheidet "nichts gewählt (Blatt
    // weggewischt)" = null von "ohne Schläger" = (null,).
    if (picked != null) {
      setState(() {
        _club = picked.$1;
        _clubPicked = true;
      });
    }
  }

  void _notifyChanged() => widget.onChanged(_round, _holeIndex);

  void _pause() => widget.onPause(_round, _holeIndex);

  /// Dunkelgrüne Distanzkarte, falls das Loch ein bekanntes Grün hat.
  Widget? _greenCard(HoleScore hole) {
    final green = widget.greens[hole.number];
    if (green == null) return null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _GreenDistances(
        green: green,
        position: _position,
        hasLocation: widget.positions != null,
        unit: widget.distanceUnit,
      ),
    );
  }

  /// Ansicht Karte (wie im Prototyp): kompakte Schläge, eine möglichst
  /// grosse Lochkarte, darunter Distanz zum Grün, Schläger und der Knopf
  /// zum Erfassen.
  ///
  /// Auf kleinen Handys (iPhone SE) bliebe für die Karte kaum Platz. Dann
  /// bekommt die Ansicht eine Mindesthöhe und wird scrollbar.
  Widget _buildMap(HoleScore hole, CourseHole mapHole) {
    const minHeight = 460.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = _mapContent(hole, mapHole);
        if (constraints.maxHeight >= minHeight) return content;
        return SingleChildScrollView(
          child: SizedBox(height: minHeight, child: content),
        );
      },
    );
  }

  /// Eigene Position, falls sie auf diesem Loch liegt.
  GeoPoint? _gpsOn(CourseHole mapHole) {
    final p = _position;
    return p != null && isOnHole(p, mapHole) ? p : null;
  }

  Widget _mapContent(HoleScore hole, CourseHole mapHole) {
    final target = _target;
    final gps = _gpsOn(mapHole);
    final ball = ballPosition(mapHole, hole.shots);

    // Vorschlag für den nächsten Schlag: vom Standort (sonst vom Ball)
    // zum Ziel, ohne Ziel zur Grünmitte.
    final from = gps ?? ball;
    final meters = from.distanceTo(target ?? mapHole.green).round();
    final distances = widget.clubDistances.isEmpty
        ? clubDistances(const [], widget.bag)
        : widget.clubDistances;
    final suggestion = suggestClub(meters, distances, widget.bag);

    final onGreen = hole.lastShot?.onGreen ?? false;

    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StrokeCounter(
            hole: hole,
            compact: true,
            onMinus: () => _updateHole((h) => h.removeStroke()),
            onPlus: () => _updateHole((h) => h.addStroke()),
            onPenalty: _choosePenalty,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: HoleMap(
              target: target,
              onTargetChanged: (t) => setState(() => _target = t),
              shots: hole.shots,
              course: widget.course!,
              hole: mapHole,
              position: _position,
              unit: widget.distanceUnit,
              overlay: _pfiffBubble(),
              aerialTiles: widget.aerialTiles,
              aerial: _aerial,
              onAerialChanged: (v) {
                setState(() => _aerial = v);
                widget.onAerialChanged?.call(v);
              },
              // Rückgängig und Verlauf schweben über der Karte, unter der
              // Quellenangabe (HoleMap ordnet sie an).
              topLeft: hole.shots.isEmpty
                  ? null
                  : _MapPill(
                      label: '↶ Rückgängig',
                      semanticLabel: 'Letzten Schlag rückgängig',
                      onPressed: () {
                        _hush();
                        _updateHole((h) => h.removeLastShot());
                      },
                    ),
              topRight: hole.shots.isEmpty
                  ? null
                  : _MapPill(
                      label: 'Verlauf · ${hole.shots.length}',
                      onPressed: () => showHoleSheet(
                        context,
                        hole,
                        unit: widget.distanceUnit,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          // IntrinsicHeight + stretch: Beide Kacheln werden so hoch wie
          // die höhere, auch wenn nur eine bei grosser Schrift wächst.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _greenTile(mapHole, from, isGps: gps != null)),
                const SizedBox(width: 8),
                Expanded(child: _clubTile(suggestion)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (_dropFor case final type?)
            _DropPanel(
              type: type,
              to: target ?? gps,
              green: mapHole.green,
              unit: widget.distanceUnit,
              onHere: (to) => _drop(mapHole, type, to),
              onBack: () => _drop(mapHole, type, ball, back: true),
              onSkip: () => setState(() => _dropFor = null),
            )
          else if (onGreen)
            _GreenPutts(
              putts: hole.putts,
              onMinus: () => _changeGreenPutts(-1),
              onPlus: () => _changeGreenPutts(1),
            )
          else
            _ballButton(mapHole, target, gps),
        ],
      ),
    );
  }

  /// Putts auf dem Grün ändern; Pfiff sagt, was daraus wird.
  void _changeGreenPutts(int delta) {
    final before = _hole;
    _updateHole((h) => h.changeGreenPutts(delta));
    if (!identical(before, _hole)) _say(_reaction(_hole));
  }

  /// Pfiff mit Sprechblase, ein- und ausgeblendet.
  Widget _pfiffBubble() {
    final bubble = _bubble;
    // AnimatedSwitcher blendet zwischen altem und neuem Kind über. Der Key
    // sagt ihm, wann es ein "neues" Kind ist (anderer Text).
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: bubble == null
          ? const SizedBox.shrink()
          : GestureDetector(
              key: ValueKey(bubble.$2),
              // Antippen schliesst sofort.
              onTap: _hush,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Pfiff(mood: bubble.$1, size: 52),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: SpeechBubble(
                        text: bubble.$2,
                        color: AppColors.surface,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// Kachel "Bis Grün": Mitte gross, vorne und hinten klein.
  Widget _greenTile(CourseHole mapHole, GeoPoint from, {required bool isGps}) {
    final green = widget.greens[mapHole.number];
    final unit = widget.distanceUnit;
    String fmt(int m) => formatDistance(m, unit);
    if (green != null && green.contains(from)) {
      return const _InfoTile(label: 'Bis Grün', value: 'Auf dem Grün');
    }
    final d = green?.distancesFrom(from);
    final center = d?.center ?? from.distanceTo(mapHole.green).round();
    final (front, back) = (d?.front, d?.back);
    return _InfoTile(
      // Ohne GPS vom Ball aus gerechnet; das soll man sehen.
      label: isGps ? 'Bis Grün' : 'Bis Grün · vom Ball',
      value: fmt(center),
      detail: front != null && back != null
          ? 'V ${fmt(front)} · H ${fmt(back)}'
          : null,
      // Wie in der Scorecard-Ansicht: "Mitte: 142 Meter".
      semanticLabel:
          'Mitte: ${convertDistance(center, unit)} '
          '${unit == DistanceUnit.meters ? 'Meter' : 'Yards'}',
    );
  }

  /// Kachel "Schläger": gewählter Schläger oder der Vorschlag.
  Widget _clubTile(Club? suggestion) {
    final club = _club;
    return _InfoTile(
      label: club != null ? 'Schläger' : 'Schläger · Vorschlag',
      value: club?.label ?? suggestion?.label ?? 'Wählen',
      onTap: () => _pickClub(suggestion),
      trailing: const Icon(
        Icons.expand_more_rounded,
        color: AppColors.textMuted,
      ),
    );
  }

  /// "Ball liegt hier" (Ziel gesetzt) oder "Ball hier (GPS)".
  Widget _ballButton(CourseHole mapHole, GeoPoint? target, GeoPoint? gps) {
    final (label, to) = target != null
        ? ('Ball liegt hier', target)
        : ('Ball hier (GPS)', gps);
    return FilledButton(
      // null = ausgegraut (kein Ziel und kein GPS auf diesem Loch).
      onPressed: to == null ? null : () => _recordShot(mapHole, to),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }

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
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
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
                            [
                              'Par ${hole.par}',
                              if (hole.lengthMeters > 0)
                                formatDistance(
                                  hole.lengthMeters,
                                  widget.distanceUnit,
                                ),
                              if (_round.tee != null) 'ab ${_round.tee}',
                            ].join(' · '),
                            style: text.labelLarge?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Umschalter neben dem Titel: spart eine ganze Zeile,
                    // die der Karte zugutekommt.
                    if (_hasMap)
                      SegmentedChoice(
                        options: const [(false, 'Scorecard'), (true, 'Karte')],
                        selected: _showMap,
                        onChanged: (v) {
                          setState(() => _showMap = v);
                          widget.onViewChanged?.call(v);
                        },
                        width: 196,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                // Expanded + Scrollen: Auf kleinen Handys passt die Karte
                // sonst nicht zwischen Kopf und Buttons.
                Expanded(
                  child: _showMap && _mapHole != null
                      ? _buildMap(hole, _mapHole!)
                      : SingleChildScrollView(
                          child: Column(
                            children: [
                              // Pfiff kommentiert das Ergebnis des Lochs.
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: SpeechBubble(
                                        text: comment,
                                        pointsRight: true,
                                        color: AppColors.surface,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Pfiff(mood: mood, size: 64),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ?_greenCard(hole),
                              AppCard(
                                child: Column(
                                  children: [
                                    _StrokeCounter(
                                      hole: hole,
                                      onMinus: () =>
                                          _updateHole((h) => h.removeStroke()),
                                      onPlus: () =>
                                          _updateHole((h) => h.addStroke()),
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
                                      // Wie auf der Karte: Liegt der Ball
                                      // dort auf dem Grün, zählen Putts
                                      // als Schläge mit.
                                      onMinus: () => _updateHole(
                                        (h) => h.changeGreenPutts(-1),
                                      ),
                                      onPlus: () => _updateHole(
                                        (h) => h.changeGreenPutts(1),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    _CounterRow(
                                      label: 'Strafschläge',
                                      value: hole.penaltyStrokes,
                                      onMinus: () => _updateHole(
                                        (h) => h.removePenalty(
                                          h.penalties.length - 1,
                                        ),
                                      ),
                                      onPlus: _choosePenalty,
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
    this.compact = false,
    this.onPenalty,
  });

  final HoleScore hole;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  /// Nur kompakt (Karte): Knopf "+ Strafe" bzw. "Strafe 2".
  final VoidCallback? onPenalty;

  /// Kleine Zeile über der Karte statt der grossen Zahl.
  final bool compact;

  Color get _color => hole.inPlay
      ? AppColors.text
      : hole.toPar < 0
      ? AppColors.green
      : hole.toPar > 1
      ? AppColors.overPar
      : AppColors.text;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        children: [
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Schläge',
                  // Eine Zeile: Umbrechen würde die Karte zusammendrücken.
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  hole.inPlay ? 'Unterwegs' : hole.scoreName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _color,
                  ),
                ),
              ],
            ),
          ),
          if (onPenalty case final onPenalty?) ...[
            _PenaltyButton(strokes: hole.penaltyStrokes, onPressed: onPenalty),
            const SizedBox(width: 8),
          ],
          SquareButton(
            label: '−',
            semanticLabel: 'Schlag weniger',
            size: 44,
            onPressed: onMinus,
          ),
          SizedBox(
            width: 48,
            child: Text(
              '${hole.strokes}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: _color,
              ),
            ),
          ),
          SquareButton(
            label: '+',
            semanticLabel: 'Schlag mehr',
            size: 44,
            onPressed: onPlus,
          ),
        ],
      );
    }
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
              hole.inPlay ? 'Unterwegs' : hole.scoreName,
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
          // Für Screenreader: welche der drei Tasten gewählt ist. Die Farbe
          // allein sieht man nur. MergeSemantics: zusammen mit dem Knopf
          // ein einziger Eintrag.
          MergeSemantics(
            child: Semantics(
              selected: option == selected,
              inMutuallyExclusiveGroup: true,
              child: FilledButton(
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
            ),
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
      // Auf dem Grün sind "vorne" und "hinten" sinnlos (vorne wäre 0 m).
      _ when position != null && green.contains(position) => 'Auf dem Grün',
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
            // Wert und Einheit bleiben auf einer Zeile. Bei grosser Schrift
            // wird der Text verkleinert, statt dass "m" umbricht.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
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

/// Auswahl des Schlägers: alle Schläger des Standard-Bags plus "ohne".
/// Gibt `(club,)` zurück, siehe [_RoundScreenState._pickClub].
class _ClubSheet extends StatelessWidget {
  const _ClubSheet({
    required this.clubs,
    required this.selected,
    this.suggestion,
  });

  final List<Club> clubs;
  final Club? selected;

  /// Vorgeschlagener Schläger: grüner Rahmen.
  final Club? suggestion;

  @override
  Widget build(BuildContext context) {
    Widget chip(Club? club) {
      final isSelected = club == selected;
      return SizedBox(
        width: 100,
        height: 48,
        child: FilledButton(
          onPressed: () => Navigator.pop(context, (club,)),
          style: FilledButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: isSelected
                ? AppColors.green
                : AppColors.surfaceMuted,
            foregroundColor: isSelected ? Colors.white : AppColors.text,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              // Vorschlag: grüner Rahmen.
              side: club != null && club == suggestion && !isSelected
                  ? const BorderSide(color: AppColors.green, width: 2)
                  : BorderSide.none,
            ),
          ),
          child: Text(
            club?.label ?? 'Ohne',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Schläger',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            // Wrap bricht Kinder in neue Zeilen um, wenn die Breite nicht
            // reicht (wie Wörter in einem Text).
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final c in clubs) chip(c), chip(null)],
            ),
          ],
        ),
      ),
    );
  }
}

const _rowLabelStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

/// Weisser runder Knopf, der über der Karte schwebt.
class _MapPill extends StatelessWidget {
  const _MapPill({
    required this.label,
    required this.onPressed,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback onPressed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      excludeSemantics: semanticLabel != null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.text,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          elevation: 2,
          shadowColor: Colors.black38,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Graue Kachel unter der Karte: kleine Überschrift, grosser Wert.
class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    this.detail,
    this.onTap,
    this.trailing,
    this.semanticLabel,
  });

  final String label;
  final String value;
  final String? detail;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      // Mindesthöhe statt fester Höhe: Bei grosser Schrift (iPhone-
      // Einstellungen) wächst die Kachel mit, statt unten überzulaufen.
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                Semantics(
                  label: semanticLabel,
                  excludeSemantics: semanticLabel != null,
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                if (detail case final detail?)
                  Text(
                    detail,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      ),
    );
  }
}

/// "Auf dem Grün · Wie viele Putts?" statt des Ball-Knopfs.
class _GreenPutts extends StatelessWidget {
  const _GreenPutts({
    required this.putts,
    required this.onMinus,
    required this.onPlus,
  });

  final int putts;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auf dem Grün',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.greenDark,
                  ),
                ),
                Text(
                  'Wie viele Putts?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.greenDark,
                  ),
                ),
              ],
            ),
          ),
          SquareButton(
            label: '−',
            semanticLabel: 'Putts weniger',
            size: 44,
            onPressed: onMinus,
          ),
          SizedBox(
            width: 40,
            child: Text(
              '$putts',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.greenDark,
              ),
            ),
          ),
          SquareButton(
            label: '+',
            semanticLabel: 'Putts mehr',
            size: 44,
            onPressed: onPlus,
          ),
        ],
      ),
    );
  }
}

/// Roter Knopf neben dem Schlagzähler auf der Karte.
class _PenaltyButton extends StatelessWidget {
  const _PenaltyButton({required this.strokes, required this.onPressed});

  final int strokes;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: strokes == 0
          ? 'Strafschlag erfassen'
          : 'Strafschläge: $strokes. Strafschlag erfassen',
      button: true,
      excludeSemantics: true,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: AppColors.dangerTint,
          foregroundColor: AppColors.danger,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: Text(
          strokes == 0 ? '+ Strafe' : 'Strafe $strokes',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Gelbliches Feld nach einer Strafe: wo wird gedroppt?
class _DropPanel extends StatelessWidget {
  const _DropPanel({
    required this.type,
    required this.to,
    required this.green,
    required this.unit,
    required this.onHere,
    required this.onBack,
    required this.onSkip,
  });

  final PenaltyType type;

  /// Angetipptes Ziel oder GPS-Position. null = noch nichts gewählt.
  final GeoPoint? to;
  final GeoPoint green;
  final DistanceUnit unit;
  final ValueChanged<GeoPoint> onHere;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  static const _ink = Color(0xFF5C3D00);

  @override
  Widget build(BuildContext context) {
    final to = this.to;
    final note = to == null
        ? 'Tippe auf die Karte, wo du den Ball droppst.'
        : 'Drop hier: noch '
              '${formatDistance(to.distanceTo(green), unit)} '
              'bis zum Grün.';
    ButtonStyle style(Color bg, Color fg) => TextButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      disabledBackgroundColor: const Color(0xFFE9D9B8),
      disabledForegroundColor: _ink.withValues(alpha: 0.6),
      minimumSize: const Size(0, 46),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.amberTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.dangerTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  penaltyIcon(type),
                  color: AppColors.danger,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Drop nach ${type.label}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    Text(
                      note,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                        height: 1.3,
                      ),
                    ),
                    if (type.dropCostsTwo)
                      const Text(
                        'Hier droppen: +2 (Platzregel E-5). Alte Stelle: +1.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                          height: 1.3,
                        ),
                      ),
                    // Sonst erfasst man den Schlag ins Aus doppelt.
                    const Text(
                      'Der Schlag zählt mit, nicht extra erfassen.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: TextButton(
                  onPressed: to == null ? null : () => onHere(to),
                  style: style(AppColors.green, Colors.white),
                  child: const Text('Hier droppen', maxLines: 1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: TextButton(
                  onPressed: onBack,
                  style: style(AppColors.surface, AppColors.text),
                  child: const Text('Alte Stelle', maxLines: 1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: TextButton(
                  onPressed: onSkip,
                  style: style(AppColors.surface, AppColors.text),
                  child: const Text('Ohne Drop', maxLines: 1),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
