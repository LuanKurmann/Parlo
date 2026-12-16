import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/osm/overpass_client.dart';
import '../models/course.dart';
import '../models/course_summary.dart';
import '../models/course_tee.dart';
import '../models/geo_point.dart';
import '../models/round_start.dart';
import '../models/settings.dart';
import '../services/aerial_tiles.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/circle_back_button.dart';
import '../widgets/course_overview.dart';
import 'hole_placement_screen.dart';
import '../widgets/square_button.dart';
import '../widgets/hole_selection_choice.dart';
import '../widgets/pfiff.dart';
import '../widgets/segmented_choice.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/tee_choice.dart';

/// Bildschirm "Platz": Übersicht, Kennzahlen und alle Löcher.
///
/// Lädt die Details beim Öffnen über [load] (aus der Datenbank oder aus
/// OSM). Der Bildschirm kennt die Datenbank nicht, er bekommt nur
/// Funktionen zum Laden und Speichern.
class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({
    super.key,
    required this.summary,
    required this.load,
    required this.onSave,
    this.reload,
    this.onStartRound,
    this.distanceUnit = DistanceUnit.meters,
    this.initialSelection = HoleSelection.all,
    this.initialTee,
    this.aerialTiles,
    this.aerial = false,
    this.onAerialChanged,
  });

  final CourseSummary summary;
  final Future<CourseDetails> Function() load;

  /// "Platzdaten neu laden": frisch aus OSM, eigene Ergänzungen bleiben.
  /// null = kein Knopf.
  final Future<CourseDetails> Function()? reload;

  /// Wird nach dem Ergänzen eines Lochs mit dem neuen Stand aufgerufen.
  final ValueChanged<CourseDetails> onSave;

  /// "Runde hier starten": Anlage, gewählter Platz und Löcher.
  /// null = kein Start-Knopf.
  final void Function(
    CourseDetails course,
    CourseLayout layout,
    HoleSelection selection,
    CourseTee? tee,
  )?
  onStartRound;
  final DistanceUnit distanceUnit;

  /// Vorgewählte Löcher auf 18-Loch-Plätzen (Einstellung "Löcher").
  final HoleSelection initialSelection;

  /// Vorgewählter Abschlag (der der letzten Runde hier), falls der Platz
  /// ihn hat.
  final String? initialTee;

  /// Luftbild für den Platz-Editor (Abschlag und Grün setzen).
  final AerialTiles? aerialTiles;
  final bool aerial;
  final ValueChanged<bool>? onAerialChanged;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  CourseDetails? _course;

  /// Fehlermeldung, wenn das Laden nicht geklappt hat.
  String? _error;

  /// Gewählter Platz der Anlage (18 Loch / 9 Loch).
  int _layoutIndex = 0;

  late HoleSelection _selection = widget.initialSelection;

  /// Gewählter Abschlag (Name). Gilt für die Längen in der Liste, das
  /// Bearbeiten eines Lochs und den Rundenstart.
  late String? _tee = widget.initialTee;

  /// Luftbild an/aus im Editor; merkt sich die Wahl, solange die Seite
  /// offen ist.
  late bool _aerial = widget.aerial;

  static const _unexpected = 'Der Platz konnte nicht geladen werden.';

  /// Läuft gerade "Neu laden"? Dann dreht sich ein Kreis im Knopf.
  bool _reloading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final course = await widget.load();
      if (!mounted) return;
      setState(() => _course = course);
    } on OverpassException catch (e) {
      // `on … catch`: fängt nur diesen Fehlertyp, mit seiner Meldung.
      if (!mounted) return;
      setState(() => _error = e.message);
    } on Object {
      // Alles andere (z. B. eine kaputte Datenbankzeile): nicht ewig die
      // Ladeanzeige drehen lassen, sondern "Nochmals versuchen" anbieten.
      if (!mounted) return;
      setState(() => _error = _unexpected);
    }
  }

  Future<void> _reload(Future<CourseDetails> Function() reload) async {
    setState(() => _reloading = true);
    // Vor dem await holen: Nach einer Pause darf man `context` nur noch
    // nach einer mounted-Prüfung benutzen.
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      final course = await reload();
      if (!mounted) return;
      setState(() {
        _course = course;
        // Hat OSM jetzt weniger Plätze, nicht ins Leere zeigen.
        if (_layoutIndex >= course.layouts.length) _layoutIndex = 0;
      });
      message = 'Platzdaten aktualisiert.';
    } on OverpassException catch (e) {
      message = '${e.message} Die gespeicherten Daten bleiben.';
    } on Object {
      message = '$_unexpected Die gespeicherten Daten bleiben.';
    }
    if (!mounted) return;
    setState(() => _reloading = false);
    // Eine ältere Meldung sofort weg, sonst stünde die neue in der
    // Warteschlange (Snackbars kommen nacheinander).
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Eigenen Platz anlegen (z. B. einen 6-Loch-Kurzplatz, der in OSM
  /// fehlt) und gleich anzeigen.
  Future<void> _addLayout(CourseDetails course) async {
    final result = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _NewLayoutSheet(taken: {for (final l in course.layouts) l.name}),
    );
    if (result == null || !mounted) return;
    final (name, count) = result;
    final updated = course.withAddedLayout(
      CourseLayout.own(name: name, holeCount: count),
    );
    setState(() {
      _course = updated;
      _layoutIndex = updated.layouts.length - 1;
    });
    widget.onSave(updated);
  }

  /// Eigenen Platz löschen, nach Rückfrage.
  Future<void> _deleteLayout(CourseDetails course, int index) async {
    final name = course.layouts[index].name;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('„$name“ löschen?'),
        content: const Text(
          'Der Platz und seine Löcher verschwinden aus der App. '
          'Gespielte Runden bleiben.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final updated = course.withoutLayout(index);
    setState(() {
      _course = updated;
      _layoutIndex = 0;
    });
    widget.onSave(updated);
  }

  Future<void> _editHole(CourseLayout layout, int number) async {
    final tee = layout.tee(_tee);
    final result = await showModalBottomSheet<_HoleEdit>(
      context: context,
      isScrollControlled: true, // Sheet darf über die Tastatur wachsen
      showDragHandle: true,
      builder: (_) => _HoleSheet(
        number: number,
        hole: layout.hole(number),
        // Ohne Spiellinie (eigenes Loch, noch nicht gesetzt) gehört die
        // Länge dem Loch: Dann setzt man zuerst Abschlag und Grün.
        tee: (layout.hole(number)?.hasLine ?? false) ? tee : null,
        unit: widget.distanceUnit,
        // Abschlag und Grün setzen: nur bei eigenen Plätzen. OSM-Löcher
        // bessert man besser in OSM selbst aus.
        canPlace: layout.own,
      ),
    );
    if (result == null || !mounted) return;
    final before = layout.hole(number) ?? CourseHole(number: number);
    if (tee != null && before.hasLine) {
      // Länge gehört zum Abschlag, das Par zum Loch.
      final withLength = tee.withLength(number, result.lengthMeters);
      _saveLayout(
        layout
            .withHole(before.withPar(result.par))
            .withTee(withLength, oldName: tee.name),
      );
      switch (result.place) {
        case _Place.tee:
          await _placeTee(number, withLength);
        case _Place.hole:
          await _placeHole(number, tee: tee);
        case _Place.none:
      }
      return;
    }
    final hole = before.withPar(result.par, lengthMeters: result.lengthMeters);
    _saveHole(layout, hole);
    if (result.place == _Place.hole) await _placeHole(number, tee: tee);
  }

  /// Abschlag und Grün von Loch [number] auf der Karte setzen (eigene
  /// Plätze). Ist [tee] gewählt und das Loch neu, gehört ihm der Abschlag.
  Future<void> _placeHole(int number, {CourseTee? tee}) async {
    final layout = _course!.layouts[_layoutIndex];
    final hole = layout.hole(number) ?? CourseHole(number: number);

    // Par ist schon gespeichert. Jetzt die Karte: Abschlag und Grün.
    final course = _course!;
    final line = await showHolePlacement(
      context,
      number: number,
      course: course,
      area: _placementArea(course, layout, number),
      line: hole.line,
      others: [
        for (final h in layout.holes)
          if (h.number != number) h,
      ],
      unit: widget.distanceUnit,
      aerialTiles: widget.aerialTiles,
      aerial: _aerial,
      onAerialChanged: (aerial) {
        _aerial = aerial;
        widget.onAerialChanged?.call(aerial);
      },
    );
    if (line == null || !mounted) return;
    var updated = _course!.layouts[_layoutIndex].withHole(hole.withLine(line));
    // Neues Loch mit gewähltem Abschlag: Der gesetzte Abschlag ist seiner.
    // Bei einem schon gesetzten Loch nicht: Wer nur das Grün verschiebt,
    // meint nicht diesen Abschlag.
    if (updated.tee(tee?.name) case final current? when !hole.hasLine) {
      updated = updated.withTee(
        current.withPosition(number, line.first),
        oldName: current.name,
      );
    }
    _saveLayout(updated);
  }

  /// Abschlag [tee] auf Loch [number] auf der Karte setzen.
  Future<void> _placeTee(int number, CourseTee tee) async {
    final course = _course!;
    final layout = course.layouts[_layoutIndex];
    final hole = layout.hole(number)!;
    final teeAt = tee.positions[number];
    final result = await showHolePlacement(
      context,
      number: number,
      course: course,
      // Das Loch zeigen, mit dem bisherigen Abschlag. `?teeAt`: nur in
      // die Liste, wenn es nicht null ist.
      area: [...hole.line, ?teeAt],
      line: hole.line,
      others: [
        for (final h in layout.holes)
          if (h.number != number) h,
      ],
      teeName: tee.name,
      teeAt: teeAt,
      unit: widget.distanceUnit,
      aerialTiles: widget.aerialTiles,
      aerial: _aerial,
      onAerialChanged: (aerial) {
        _aerial = aerial;
        widget.onAerialChanged?.call(aerial);
      },
    );
    if (result == null || !mounted) return;
    final current = _course!.layouts[_layoutIndex];
    final latest = current.tee(tee.name) ?? tee;
    _saveLayout(
      current.withTee(
        latest.withPosition(number, result.single),
        oldName: latest.name,
      ),
    );
  }

  void _saveHole(CourseLayout layout, CourseHole hole) =>
      _saveLayout(layout.withHole(hole));

  void _saveLayout(CourseLayout layout, {String? Function()? tee}) {
    final course = _course!.withLayout(_layoutIndex, layout);
    setState(() {
      _course = course;
      if (tee != null) _tee = tee();
    });
    widget.onSave(course);
  }

  Future<void> _addTee(CourseLayout layout) async {
    final result = await addTee(context, layout);
    if (result == null || !mounted) return;
    final (updated, name) = result;
    _saveLayout(updated, tee: () => name);
  }

  Future<void> _editTee(CourseLayout layout, CourseTee tee) async {
    final result = await editTee(context, layout, tee);
    if (result == null || !mounted) return;
    final (updated, name) = result;
    _saveLayout(updated, tee: () => name);
  }

  /// Was die Editor-Karte zuerst zeigt: das Loch selbst, sonst das
  /// vorherige (das nächste liegt meist in der Nähe), sonst die Anlage.
  List<GeoPoint> _placementArea(
    CourseDetails course,
    CourseLayout layout,
    int number,
  ) {
    final own = layout.hole(number);
    if (own != null && own.hasLine) return own.line;
    final before = layout.hole(number - 1);
    if (before != null && before.hasLine) return before.line;
    return _focus(course, layout);
  }

  @override
  Widget build(BuildContext context) {
    final course = _course;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Row(
              children: [
                CircleBackButton(),
                SizedBox(width: 12),
                Text('PLATZ', style: AppTheme.overline),
              ],
            ),
            const SizedBox(height: 16),
            if (course == null)
              _error == null
                  ? const _Loading()
                  : _LoadError(message: _error!, onRetry: _load)
            else
              ..._content(course),
            const SizedBox(height: 16),
            const Text(
              'Platzdaten © OpenStreetMap-Mitwirkende',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textSubtle),
            ),
            if (widget.reload case final reload? when course != null)
              Center(
                child: TextButton.icon(
                  onPressed: _reloading ? null : () => _reload(reload),
                  icon: _reloading
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(_reloading ? 'Lädt …' : 'Platzdaten neu laden'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(CourseDetails course) {
    final summary = widget.summary;
    if (course.layouts.isEmpty) {
      return [
        _Title(summary: summary, subtitle: summary.place),
        const SizedBox(height: 16),
        const _Hint(
          text:
              'In OpenStreetMap sind für diesen Platz noch keine Löcher '
              'eingetragen.',
        ),
        const SizedBox(height: 12),
        _addLayoutButton(course),
      ];
    }
    final layout = course.layouts[_layoutIndex];
    final unit = widget.distanceUnit;
    final toComplete = layout.holesToComplete;
    // Hat der andere Platz der Anlage keinen Abschlag mit diesem Namen,
    // gilt keiner.
    final tee = layout.tee(_tee);

    return [
      SizedBox(
        height: 190,
        child: CourseOverview(course: course, focus: _focus(course, layout)),
      ),
      const SizedBox(height: 16),
      _Title(
        summary: summary,
        subtitle: course.layouts.length > 1
            ? '${summary.place} · ${course.layouts.length} Plätze'
            : summary.place,
      ),
      if (course.layouts.length > 1) ...[
        const SizedBox(height: 14),
        SegmentedChoice(
          width: double.infinity,
          options: [for (final (i, l) in course.layouts.indexed) (i, l.name)],
          selected: _layoutIndex,
          onChanged: (i) => setState(() => _layoutIndex = i),
        ),
      ],
      const SizedBox(height: 14),
      Row(
        children: [
          _Stat(value: '${layout.expectedHoles}', label: 'Löcher'),
          const SizedBox(width: 8),
          _Stat(value: layout.par?.toString() ?? '–', label: 'Par'),
          const SizedBox(width: 8),
          _Stat(
            value: switch (layout.lengthMetersFrom(tee)) {
              final m? => formatDistance(m, unit),
              null => '–',
            },
            label: 'Länge',
          ),
        ],
      ),
      if (toComplete.isNotEmpty) ...[
        const SizedBox(height: 14),
        _Hint(
          text: toComplete.length == 1
              ? 'Bei Loch ${toComplete.single} fehlt das Par. '
                    'Tippe darauf, um es zu ergänzen.'
              : 'Bei ${toComplete.length} Löchern fehlen Angaben. '
                    'Tippe auf ein Loch, um es zu ergänzen.',
        ),
      ],
      const SizedBox(height: 22),
      TeeChoice(
        tees: layout.tees,
        selected: tee?.name,
        onChanged: (name) => setState(() => _tee = name),
        onAdd: () => _addTee(layout),
        onEdit: (t) => _editTee(layout, t),
      ),
      const SizedBox(height: 22),
      Text(
        tee == null ? 'LÖCHER' : 'LÖCHER · AB ${tee.name.toUpperCase()}',
        style: AppTheme.overline,
      ),
      const SizedBox(height: 10),
      AppCard(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var n = 1; n <= layout.expectedHoles; n++)
                _HoleRow(
                  number: n,
                  hole: layout.hole(n),
                  length: layout.lengthFor(n, tee),
                  unit: unit,
                  last: n == layout.expectedHoles,
                  onTap: () => _editHole(layout, n),
                ),
            ],
          ),
        ),
      ),
      if (widget.onStartRound case final onStart?) ...[
        const SizedBox(height: 22),
        if (layout.isComplete && layout.expectedHoles == 18) ...[
          HoleSelectionChoice(
            selected: _selection,
            onChanged: (s) => setState(() => _selection = s),
          ),
          const SizedBox(height: 14),
        ],
        FilledButton(
          // null = ausgegraut: Erst wenn alle Löcher ein Par haben.
          onPressed: layout.isComplete
              ? () => onStart(course, layout, _selection, tee)
              : null,
          child: const Text('Runde hier starten'),
        ),
        if (!layout.isComplete) ...[
          const SizedBox(height: 8),
          const Text(
            'Ergänze zuerst die fehlenden Löcher.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
        ],
      ],
      const SizedBox(height: 16),
      _addLayoutButton(course),
      if (layout.own)
        Center(
          child: TextButton.icon(
            onPressed: () => _deleteLayout(course, _layoutIndex),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text('„${layout.name}“ löschen'),
          ),
        ),
    ];
  }

  Widget _addLayoutButton(CourseDetails course) => Center(
    child: TextButton.icon(
      onPressed: () => _addLayout(course),
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text('Eigenen Platz hinzufügen'),
    ),
  );

  /// Ausschnitt der Übersicht: der Umriss des Platzes. Eigene Plätze haben
  /// keinen, dann die ganze Anlage (alle Umrisse und Spiellinien).
  List<GeoPoint> _focus(CourseDetails course, CourseLayout layout) {
    if (layout.boundary.isNotEmpty) return layout.boundary;
    final lines = [for (final h in layout.holes) ...h.line];
    if (lines.isNotEmpty) return lines;
    return [
      for (final l in course.layouts) ...l.boundary,
      for (final l in course.layouts)
        for (final h in l.holes) ...h.line,
    ];
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.summary, required this.subtitle});

  final CourseSummary summary;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(summary.name, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        radius: 20,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.amberTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.edit_note_rounded, color: AppColors.bogeyText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: AppColors.bogeyText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HoleRow extends StatelessWidget {
  const _HoleRow({
    required this.number,
    required this.hole,
    required this.length,
    required this.unit,
    required this.last,
    required this.onTap,
  });

  final int number;
  final CourseHole? hole;

  /// Länge ab dem gewählten Abschlag (oder die des Lochs).
  final int? length;
  final DistanceUnit unit;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final par = hole?.par;
    // Lokale Kopie: Nur sie wird nach `!= null` als int erkannt.
    final length = this.length;
    final incomplete = par == null;

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.surfaceMuted)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '$number',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              child: Text(
                incomplete
                    ? 'Angaben fehlen'
                    : [
                        'Par $par',
                        if (length != null) formatDistance(length, unit),
                      ].join(' · '),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: incomplete ? AppColors.danger : AppColors.text,
                ),
              ),
            ),
            if (hole?.handicap case final hcp?)
              Text(
                'Hcp $hcp',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSubtle,
                ),
              ),
            const SizedBox(width: 6),
            Icon(
              incomplete ? Icons.add_circle_rounded : Icons.edit_rounded,
              size: incomplete ? 22 : 16,
              color: incomplete ? AppColors.danger : AppColors.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Unteres Fenster zum Ergänzen oder Korrigieren eines Lochs.
/// Gibt (Par, Länge in Metern oder null) zurück.
class _HoleSheet extends StatefulWidget {
  const _HoleSheet({
    required this.number,
    required this.hole,
    required this.unit,
    this.tee,
    this.canPlace = false,
  });

  final int number;
  final CourseHole? hole;
  final DistanceUnit unit;

  /// Gewählter Abschlag: Die Länge gilt dann für ihn, nicht fürs Loch.
  final CourseTee? tee;

  /// Knopf "Auf der Karte setzen" zeigen (eigene Plätze).
  final bool canPlace;

  @override
  State<_HoleSheet> createState() => _HoleSheetState();
}

class _HoleSheetState extends State<_HoleSheet> {
  late int _par = widget.hole?.par ?? 4;

  /// Ein Controller verwaltet den Text eines Textfelds. Er muss in
  /// `dispose` wieder freigegeben werden.
  late final _length = TextEditingController(
    text: switch (widget.tee != null
        ? widget.tee!.lengths[widget.number]
        : widget.hole?.manualLengthMeters) {
      final m? =>
        widget.unit == DistanceUnit.yards ? '${(m / 0.9144).round()}' : '$m',
      null => '',
    },
  );

  @override
  void dispose() {
    _length.dispose();
    super.dispose();
  }

  /// Längstes erlaubtes Loch. Die längsten Löcher der Welt haben knapp
  /// 1000 m; mehr ist ein Tippfehler.
  static const _maxMeters = 1000;

  /// Eingegebene Länge in Metern, null = leer.
  int? get _meters {
    final entered = int.tryParse(_length.text);
    if (entered == null) return null;
    return widget.unit == DistanceUnit.yards
        ? (entered * 0.9144).round()
        : entered;
  }

  /// Leer (freiwillig) oder 1–1000 m.
  bool get _lengthValid {
    final m = _meters;
    return m == null || (m >= 1 && m <= _maxMeters);
  }

  void _save({_Place place = _Place.none}) {
    final meters = _meters;
    final _HoleEdit edit = (par: _par, lengthMeters: meters, place: place);
    Navigator.of(context).pop(edit);
  }

  @override
  Widget build(BuildContext context) {
    final hasLine = widget.hole?.hasLine ?? false;
    final unitLabel = widget.unit == DistanceUnit.yards ? 'yd' : 'm';
    final tee = widget.tee;
    // Mit Abschlag und Spiellinie: dessen Lage setzen (das Grün steht).
    final placeTee = tee != null && hasLine;
    // Ohne eigene Länge gilt die des Lochs; sie steht als Vorschlag im
    // leeren Feld.
    final holeLength = switch (widget.hole?.lengthMeters) {
      final m? => convertDistance(m, widget.unit),
      null => null,
    };

    return Padding(
      // Platz für die Tastatur lassen.
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Loch ${widget.number}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          const Text('PAR', style: AppTheme.overline),
          const SizedBox(height: 8),
          SegmentedChoice(
            width: double.infinity,
            options: const [(3, '3'), (4, '4'), (5, '5'), (6, '6')],
            selected: _par,
            onChanged: (p) => setState(() => _par = p),
          ),
          // Eigene Plätze: Abschlag und Grün des Lochs, auch wenn ein
          // Abschlag gewählt ist (sonst käme man nicht mehr ans Grün).
          if (widget.canPlace) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _lengthValid ? () => _save(place: _Place.hole) : null,
              icon: const Icon(Icons.place_outlined, size: 18),
              label: Text(
                !hasLine
                    ? 'Abschlag und Grün auf der Karte setzen'
                    : placeTee
                    ? 'Loch auf der Karte ändern'
                    : 'Auf der Karte ändern · '
                          '${formatDistance(widget.hole!.lengthMeters!, widget.unit)}',
              ),
            ),
          ],
          if (placeTee) ...[
            SizedBox(height: widget.canPlace ? 8 : 16),
            OutlinedButton.icon(
              onPressed: _lengthValid ? () => _save(place: _Place.tee) : null,
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(
                tee.positions.containsKey(widget.number)
                    ? 'Abschlag ${tee.name} auf der Karte ändern'
                    : 'Abschlag ${tee.name} auf der Karte setzen',
              ),
            ),
          ],
          // Länge nur abfragen, wenn es keine Spiellinie gibt. Ab einem
          // Abschlag immer: Die Linie kennt nur einen.
          if (!hasLine || tee != null) ...[
            const SizedBox(height: 16),
            Text(
              tee == null
                  ? 'LÄNGE (FREIWILLIG)'
                  : 'LÄNGE AB ${tee.name.toUpperCase()} (FREIWILLIG)',
              style: AppTheme.overline,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _length,
              keyboardType: TextInputType.number,
              // Nur Ziffern, höchstens 4 (mehr ist nie gültig).
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              // Neu zeichnen, damit Hinweis und Knopf mitkommen.
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: tee != null && holeLength != null
                    ? '$holeLength'
                    : 'z. B. 350',
                suffixText: unitLabel,
                errorText: _lengthValid
                    ? null
                    : widget.unit == DistanceUnit.yards
                    // Grösste Eingabe, die gerundet noch 1000 m ergibt.
                    ? 'Zwischen 1 und ${((_maxMeters + 0.5) / 0.9144).floor()} yd'
                    : 'Zwischen 1 und $_maxMeters m',
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _lengthValid ? _save : null,
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Pfiff(mood: PfiffMood.think, size: 110),
          SizedBox(height: 12),
          SpeechBubble(text: 'Ich hole die Platzdaten …'),
          SizedBox(height: 20),
          CircularProgressIndicator(),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Pfiff(mood: PfiffMood.sad, size: 110),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onRetry,
            child: const Text('Nochmals versuchen'),
          ),
        ],
      ),
    );
  }
}

/// Fenster "Eigener Platz": Name und Anzahl Löcher. Gibt (Name, Anzahl)
/// zurück.
class _NewLayoutSheet extends StatefulWidget {
  const _NewLayoutSheet({required this.taken});

  /// Namen, die es auf der Anlage schon gibt.
  final Set<String> taken;

  @override
  State<_NewLayoutSheet> createState() => _NewLayoutSheetState();
}

class _NewLayoutSheetState extends State<_NewLayoutSheet> {
  int _count = 6;

  /// Leer = Vorschlag "6 Loch" (passt sich der Anzahl an).
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _effectiveName {
    final typed = _name.text.trim();
    return typed.isEmpty ? '$_count Loch' : typed;
  }

  @override
  Widget build(BuildContext context) {
    final name = _effectiveName;
    final taken = widget.taken.contains(name);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Eigener Platz',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          const Text(
            'Für Plätze, die in OpenStreetMap fehlen, z. B. ein Kurzplatz.',
            style: TextStyle(fontSize: 14, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          const Text('LÖCHER', style: AppTheme.overline),
          const SizedBox(height: 8),
          Row(
            children: [
              SquareButton(
                label: '−',
                semanticLabel: 'Ein Loch weniger',
                size: 48,
                onPressed: () =>
                    setState(() => _count = (_count - 1).clamp(1, 18)),
              ),
              Expanded(
                child: Text(
                  '$_count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SquareButton(
                label: '+',
                semanticLabel: 'Ein Loch mehr',
                size: 48,
                onPressed: () =>
                    setState(() => _count = (_count + 1).clamp(1, 18)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Name',
              hintText: '$_count Loch',
              errorText: !taken
                  ? null
                  // Leeres Feld: Der Name kommt aus der Lochzahl und steht
                  // nirgends sichtbar, darum hier nennen.
                  : _name.text.trim().isEmpty
                  ? '„$name“ gibt es schon. Gib einen eigenen Namen ein.'
                  : '„$name“ gibt es schon.',
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: taken
                ? null
                : () => Navigator.of(context).pop((name, _count)),
            child: const Text('Platz anlegen'),
          ),
        ],
      ),
    );
  }
}

/// Ergebnis des Loch-Fensters. [place]: danach Abschlag und Grün auf der
/// Karte setzen.
typedef _HoleEdit = ({int par, int? lengthMeters, _Place place});

/// Was nach dem Speichern auf der Karte gesetzt wird.
enum _Place {
  /// Nichts, nur Par und Länge.
  none,

  /// Abschlag und Grün des Lochs (eigene Plätze).
  hole,

  /// Nur die Lage des gewählten Abschlags.
  tee,
}
