import 'course_tee.dart';
import 'geo_point.dart';

/// Art eines Elements auf der Karte. Die Reihenfolge hier ist auch die
/// Zeichen-Reihenfolge: Weiter unten Liegendes wird später (also oben
/// drauf) gezeichnet, z. B. das Grün über dem Fairway.
enum FeatureKind {
  // Flächen
  woods, // Wald
  scrub, // Gebüsch
  wetland, // Feuchtgebiet, Schilf
  rough,
  drivingRange,
  fairway,
  tee,
  green,
  bunker,
  water, // Teich, See, Wasserhindernis
  building,
  // Linien
  outOfBounds, // Aus-Grenze
  stream, // Bach, Graben
  road,
  path, // Fussweg, Cart-Weg, Feldweg
  treeRow, // Baumreihe
  // Punkte
  tree, // Einzelbaum
  pin, // Fahnenposition auf dem Grün
}

/// Punkte als JSON: [Breite, Länge], auf 7 Stellen gerundet (ca. 1 cm).
/// Kürzer als {"lat": …, "lon": …}, das spart bei Tausenden Punkten Platz.
List<double> _pointToJson(GeoPoint p) => [
  double.parse(p.lat.toStringAsFixed(7)),
  double.parse(p.lon.toStringAsFixed(7)),
];

GeoPoint _pointFromJson(Object? json) {
  final [lat, lon] = (json as List).cast<num>();
  return GeoPoint(lat.toDouble(), lon.toDouble());
}

List<GeoPoint> _lineFromJson(Object? json) => [
  for (final p in json as List) _pointFromJson(p),
];

/// Ein Element der Karte: eine Fläche, eine Linie oder ein Punkt.
class MapFeature {
  const MapFeature({required this.kind, required this.rings});

  factory MapFeature.fromJson(Map<String, dynamic> json) => MapFeature(
    // `byName`: aus dem Text "tree" wird wieder FeatureKind.tree.
    kind: FeatureKind.values.byName(json['k'] as String),
    rings: [for (final r in json['r'] as List) _lineFromJson(r)],
  );

  Map<String, dynamic> toJson() => {
    'k': kind.name,
    'r': [
      for (final r in rings) [for (final p in r) _pointToJson(p)],
    ],
  };

  final FeatureKind kind;

  /// Die Koordinaten. Fläche: ein oder mehrere Ringe (Aussenrand und
  /// "Löcher", z. B. eine Insel im Teich). Linie: meist ein Ring, der
  /// nicht geschlossen ist. Punkt: ein Ring mit einem Punkt.
  final List<List<GeoPoint>> rings;
}

/// Ein Loch, wie OSM es beschreibt: eine Linie vom Abschlag zum Grün.
class CourseHole {
  const CourseHole({
    required this.number,
    this.line = const [],
    this.par,
    this.handicap,
    this.manualLengthMeters,
  });

  factory CourseHole.fromJson(Map<String, dynamic> json) => CourseHole(
    number: json['n'] as int,
    par: json['par'] as int?,
    handicap: json['hcp'] as int?,
    manualLengthMeters: json['len'] as int?,
    line: _lineFromJson(json['line']),
  );

  Map<String, dynamic> toJson() => {
    'n': number,
    'par': par,
    'hcp': handicap,
    'len': manualLengthMeters,
    'line': [for (final p in line) _pointToJson(p)],
  };

  final int number;

  /// null = in OSM nicht eingetragen.
  final int? par;

  /// Schwierigkeit 1 (schwerstes) bis 18. null = unbekannt.
  final int? handicap;

  /// Spiellinie: erster Punkt Abschlag, letzter Punkt Grün.
  /// Leer bei Löchern, die man von Hand ergänzt hat.
  final List<GeoPoint> line;

  /// Von Hand eingetragene Länge. Hat Vorrang vor der Spiellinie.
  final int? manualLengthMeters;

  /// Hat das Loch eine Spiellinie aus OSM (also eine Karte)?
  bool get hasLine => line.length >= 2;

  GeoPoint get tee => line.first;
  GeoPoint get green => line.last;

  /// Länge in Metern: von Hand eingetragen oder entlang der Spiellinie.
  /// null = unbekannt.
  int? get lengthMeters =>
      manualLengthMeters ?? (hasLine ? pathLength(line).round() : null);

  /// Kopie mit Spiellinie [line] (Abschlag, Grün), im Platz-Editor
  /// gesetzt. Eine von Hand eingetragene Länge fällt weg: Die Länge kommt
  /// jetzt aus der Linie.
  CourseHole withLine(List<GeoPoint> line) =>
      CourseHole(number: number, line: line, par: par, handicap: handicap);

  /// Kopie, deren Spiellinie bei [start] beginnt (anderer Abschlag), siehe
  /// [pathFrom]. Ohne Spiellinie unverändert.
  CourseHole startingAt(GeoPoint start) => hasLine
      ? CourseHole(
          number: number,
          line: pathFrom(line, start),
          par: par,
          handicap: handicap,
          manualLengthMeters: manualLengthMeters,
        )
      : this;

  /// Kopie mit neuem Par und neuer Länge (beim Ergänzen).
  CourseHole withPar(int par, {int? lengthMeters}) => CourseHole(
    number: number,
    line: line,
    par: par,
    handicap: handicap,
    manualLengthMeters: lengthMeters ?? manualLengthMeters,
  );

  /// Gleich, wenn der Inhalt gleich ist. Die Runde baut das Loch bei
  /// jedem Neuzeichnen neu ([startingAt]); ohne diesen Vergleich hielte
  /// die Karte es jedes Mal für ein anderes Loch und setzte den Zoom
  /// zurück.
  @override
  bool operator ==(Object other) =>
      other is CourseHole &&
      other.number == number &&
      other.par == par &&
      other.handicap == handicap &&
      other.manualLengthMeters == manualLengthMeters &&
      _sameLine(other.line, line);

  @override
  int get hashCode => Object.hash(
    number,
    par,
    handicap,
    manualLengthMeters,
    Object.hashAll(line),
  );

  static bool _sameLine(List<GeoPoint> a, List<GeoPoint> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Ein Platz innerhalb einer Anlage, z. B. "18 Loch" und "9 Loch" beim
/// Golfpark Moossee. Die meisten Anlagen haben nur einen.
class CourseLayout {
  const CourseLayout({
    required this.name,
    required this.holes,
    required this.boundary,
    this.holeCount,
    this.own = false,
    this.tees = const [],
  });

  /// Selbst erfasster Platz mit [holeCount] Löchern, noch ohne Angaben.
  const CourseLayout.own({required this.name, required int this.holeCount})
    : holes = const [],
      boundary = const [],
      own = true,
      tees = const [];

  factory CourseLayout.fromJson(Map<String, dynamic> json) => CourseLayout(
    name: json['name'] as String,
    boundary: _lineFromJson(json['boundary']),
    holes: [
      for (final h in json['holes'] as List)
        CourseHole.fromJson(h as Map<String, dynamic>),
    ],
    // Ältere gespeicherte Plätze haben diese Felder nicht: null bzw. false.
    holeCount: json['count'] as int?,
    own: json['own'] as bool? ?? false,
    tees: [
      for (final t in (json['tees'] as List?) ?? const [])
        CourseTee.fromJson(t as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'boundary': [for (final p in boundary) _pointToJson(p)],
    'holes': [for (final h in holes) h.toJson()],
    if (holeCount != null) 'count': holeCount,
    if (own) 'own': true,
    if (tees.isNotEmpty) 'tees': [for (final t in tees) t.toJson()],
  };

  final String name;

  /// Feste Zahl Löcher (eigene Plätze, z. B. 6). null = aus den Löchern
  /// ableiten, siehe [expectedHoles].
  final int? holeCount;

  /// Selbst erfasst, nicht aus OSM. Bleibt beim Neu-Laden erhalten.
  final bool own;

  /// Nach Nummer sortiert. Kann Lücken haben, wenn OSM Löcher fehlen.
  final List<CourseHole> holes;

  /// Umriss des Platzes.
  final List<GeoPoint> boundary;

  /// Selbst angelegte Abschläge (z. B. „58“, „54“ oder „Gelb“), in der
  /// Reihenfolge, in der man sie angelegt hat. OSM kennt keine Namen
  /// dafür, deshalb bleiben sie beim Neu-Laden erhalten.
  final List<CourseTee> tees;

  /// Der Abschlag mit Namen [name] (Gross/klein egal), oder null.
  CourseTee? tee(String? name) =>
      name == null ? null : tees.where((t) => t.isNamed(name)).firstOrNull;

  /// Länge von Loch [number] ab Abschlag [tee], die erste bekannte von:
  /// 1. von Hand eingetragen (am genauesten, z. B. von der Scorecard),
  /// 2. berechnet aus der Lage des Abschlags und der Spiellinie,
  /// 3. die des Lochs (von Hand oder aus OSM).
  /// null = unbekannt.
  int? lengthFor(int number, CourseTee? tee) {
    if (tee?.lengths[number] case final manual?) return manual;
    final hole = this.hole(number);
    if (tee?.positions[number] case final at? when hole != null) {
      final from = hole.startingAt(at);
      if (from.hasLine) return pathLength(from.line).round();
    }
    return hole?.lengthMeters;
  }

  /// Loch [number] so, wie man es ab Abschlag [tee] spielt: Die Spiellinie
  /// beginnt an dessen Lage, falls bekannt. null = Loch fehlt.
  CourseHole? holeFrom(int number, CourseTee? tee) {
    final hole = this.hole(number);
    if (hole == null) return null;
    return switch (tee?.positions[number]) {
      final at? => hole.startingAt(at),
      null => hole,
    };
  }

  /// Gesamtlänge ab Abschlag [tee], wenn alle Längen bekannt sind.
  int? lengthMetersFrom(CourseTee? tee) {
    if (!isComplete) return null;
    var sum = 0;
    for (final h in holes) {
      final length = lengthFor(h.number, tee);
      if (length == null) return null;
      sum += length;
    }
    return sum;
  }

  /// Kopie mit diesen Abschlägen.
  /// Kopie mit anderem Namen.
  CourseLayout renamed(String name) => CourseLayout(
    name: name,
    boundary: boundary,
    holeCount: holeCount,
    own: own,
    holes: holes,
    tees: tees,
  );

  /// Wie viele Löcher mit Spiellinie beginnen in [other] (fast) am selben
  /// Ort? Damit erkennt "Neu laden" einen Platz, den OSM jetzt anders
  /// benennt.
  int sharedHoles(CourseLayout other) {
    var count = 0;
    for (final h in holes) {
      final o = other.hole(h.number);
      if (h.hasLine && o != null && o.hasLine) {
        if (h.tee.distanceTo(o.tee) < 60) count++;
      }
    }
    return count;
  }

  CourseLayout withTees(List<CourseTee> tees) => CourseLayout(
    name: name,
    boundary: boundary,
    holeCount: holeCount,
    own: own,
    holes: holes,
    tees: tees,
  );

  /// Kopie, in der [tee] ersetzt ist (gleicher Name wie [oldName]) oder,
  /// ohne [oldName], hinten angefügt wird.
  CourseLayout withTee(CourseTee tee, {String? oldName}) => withTees([
    for (final t in tees)
      if (oldName != null && t.isNamed(oldName)) tee else t,
    if (oldName == null) tee,
  ]);

  /// Kopie ohne den Abschlag [name].
  CourseLayout withoutTee(String name) =>
      withTees([...tees.where((t) => !t.isNamed(name))]);

  /// Wie viele Löcher der Platz haben sollte: bei eigenen Plätzen die
  /// gewählte Zahl, sonst abgeleitet von der höchsten Lochnummer: bis 9
  /// neun, darüber 18. Ausnahme Kurzplätze: höchstens 6 Löcher und alle
  /// von 1 an lückenlos in OSM, dann genau so viele. (Fehlen Nummern,
  /// ist es eher ein unvollständig erfasster 9-Loch-Platz.)
  int get expectedHoles {
    if (holeCount case final count?) return count;
    final highest = holes.isEmpty ? 0 : holes.last.number;
    final complete = holes.length == highest;
    if (highest > 0 && highest <= 6 && complete) return highest;
    return highest <= 9 ? 9 : 18;
  }

  /// Lochnummern, die in OSM fehlen.
  List<int> get missingHoles {
    final known = {for (final h in holes) h.number};
    return [
      for (var n = 1; n <= expectedHoles; n++)
        if (!known.contains(n)) n,
    ];
  }

  /// Löcher, die man vor dem Spielen ergänzen muss: fehlende und solche
  /// ohne Par.
  List<int> get holesToComplete => [
    ...missingHoles,
    for (final h in holes)
      if (h.par == null) h.number,
  ]..sort();

  /// Bereit zum Spielen: alle Löcher da, jedes mit Par.
  bool get isComplete => holesToComplete.isEmpty;

  /// Gesamt-Par, wenn alle Löcher ein Par haben.
  int? get par => isComplete ? holes.fold<int>(0, (s, h) => s + h.par!) : null;

  /// Gesamtlänge in Metern, wenn alle Längen bekannt sind.
  int? get lengthMeters {
    if (!isComplete || holes.any((h) => h.lengthMeters == null)) return null;
    return holes.fold<int>(0, (s, h) => s + h.lengthMeters!);
  }

  /// Das Loch mit Nummer [number], oder null, wenn es (noch) fehlt.
  CourseHole? hole(int number) =>
      holes.where((h) => h.number == number).firstOrNull;

  /// Siehe [CourseDetails.keepingEditsFrom].
  CourseLayout _keepingEditsFrom(CourseLayout old) {
    // Abschläge gibt es nur selbst angelegt: die alten behalten.
    var merged = withTees(old.tees);
    for (final before in old.holes) {
      final fresh = hole(before.number);
      if (fresh == null) {
        merged = merged.withHole(before);
        continue;
      }
      final par = fresh.par ?? before.par;
      if (par == null) continue;
      if (par != fresh.par || before.manualLengthMeters != null) {
        merged = merged.withHole(
          fresh.withPar(par, lengthMeters: before.manualLengthMeters),
        );
      }
    }
    return merged;
  }

  /// Kopie, in der [hole] ersetzt oder neu eingefügt ist.
  CourseLayout withHole(CourseHole hole) => CourseLayout(
    name: name,
    boundary: boundary,
    holeCount: holeCount,
    own: own,
    tees: tees,
    holes: [...holes.where((h) => h.number != hole.number), hole]
      ..sort((a, b) => a.number.compareTo(b.number)),
  );
}

/// Alles, was wir aus OSM über eine Anlage wissen.
class CourseDetails {
  const CourseDetails({
    required this.name,
    required this.layouts,
    required this.features,
  });

  factory CourseDetails.fromJson(Map<String, dynamic> json) => CourseDetails(
    name: json['name'] as String,
    layouts: [
      for (final l in json['layouts'] as List)
        CourseLayout.fromJson(l as Map<String, dynamic>),
    ],
    features: [
      for (final f in json['features'] as List)
        MapFeature.fromJson(f as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'layouts': [for (final l in layouts) l.toJson()],
    'features': [for (final f in features) f.toJson()],
  };

  /// Kopie, in der der Platz an Stelle [index] ersetzt ist.
  CourseDetails withLayout(int index, CourseLayout layout) => CourseDetails(
    name: name,
    layouts: [for (final (i, l) in layouts.indexed) i == index ? layout : l],
    features: features,
  );

  /// Frisch aus OSM geladen ("Neu laden"): Behält, was man selbst ergänzt
  /// hat ([old] ist der gespeicherte Stand). Pro Platz:
  /// - OSM hat ein Par: OSM gilt. Sonst bleibt das eigene Par.
  /// - Eine eigene Länge bleibt (die gibt es nur von Hand).
  /// - Ein Loch, das OSM weiterhin fehlt, bleibt so, wie man es ergänzt hat.
  /// - Abschläge bleiben.
  /// - Eigene Plätze ([CourseLayout.own]) bleiben ganz erhalten.
  ///
  /// Welcher alte Platz zu welchem neuen gehört: zuerst nach der Lage der
  /// Löcher, sonst nach dem Namen. Der Name allein genügt nicht, denn OSM-
  /// Plätze heissen nach ihrer Lochzahl ("18 Loch", "9 Loch") oder wie die
  /// Anlage, und das ändert sich, sobald in OSM ein Platz dazukommt. Ein
  /// wiedergefundener Platz behält seinen alten Namen, damit gespielte
  /// Runden ihn finden. Ein Platz, den OSM nicht mehr liefert, bleibt, wie
  /// er war.
  CourseDetails keepingEditsFrom(CourseDetails old) {
    final before = [
      for (final l in old.layouts)
        if (!l.own) l,
    ];
    final own = [
      for (final l in old.layouts)
        if (l.own) l,
    ];
    // Index in [layouts] -> der alte Platz dazu.
    final pairs = <int, CourseLayout>{};

    bool free(int i) => !pairs.containsKey(i);
    final unmatched = <CourseLayout>[];
    for (final b in before) {
      var best = -1, bestShared = 0;
      for (var i = 0; i < layouts.length; i++) {
        final shared = free(i) ? b.sharedHoles(layouts[i]) : 0;
        if (shared > bestShared) (best, bestShared) = (i, shared);
      }
      if (best >= 0) {
        pairs[best] = b;
      } else {
        unmatched.add(b);
      }
    }
    final gone = <CourseLayout>[];
    for (final b in unmatched) {
      final i = layouts.indexWhere((l) => l.name == b.name);
      if (i >= 0 && free(i)) {
        pairs[i] = b;
      } else {
        gone.add(b);
      }
    }

    final freshNames = {for (final l in layouts) l.name};
    final ownNames = {for (final l in own) l.name};
    return CourseDetails(
      name: name,
      features: features,
      layouts: [
        for (final (i, layout) in layouts.indexed)
          switch (pairs[i]) {
            null => layout,
            final b => layout._keepingEditsFrom(b),
          }.renamed(_nameFor(layout.name, pairs[i], freshNames, ownNames)),
        ...gone,
        ...own,
      ],
    );
  }

  /// Name eines frisch geladenen Platzes: der alte, wenn er frei ist; nie
  /// der eines eigenen Platzes.
  static String _nameFor(
    String fresh,
    CourseLayout? before,
    Set<String> freshNames,
    Set<String> ownNames,
  ) {
    var result = fresh;
    if (before != null &&
        before.name != fresh &&
        !freshNames.contains(before.name)) {
      result = before.name;
    }
    return ownNames.contains(result) ? '$result (OSM)' : result;
  }

  /// Kopie mit einem zusätzlichen Platz am Ende.
  CourseDetails withAddedLayout(CourseLayout layout) => CourseDetails(
    name: name,
    layouts: [...layouts, layout],
    features: features,
  );

  /// Kopie ohne den Platz an Stelle [index].
  CourseDetails withoutLayout(int index) => CourseDetails(
    name: name,
    layouts: [...layouts]..removeAt(index),
    features: features,
  );

  final String name;
  final List<CourseLayout> layouts;

  /// Alle Elemente für die Karte, in Zeichen-Reihenfolge sortiert.
  final List<MapFeature> features;
}
