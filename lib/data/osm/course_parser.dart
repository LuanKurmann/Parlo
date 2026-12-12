import '../../models/course.dart';
import '../../models/geo_point.dart';

/// Macht aus einer Overpass-Antwort (JSON mit `out geom`) ein
/// [CourseDetails].
///
/// [osmIds] sind die Umrisse der Anlage, z. B. ["way/164019638"].
/// Reine Funktion ohne Netzwerk, deshalb gut mit gespeicherten
/// Beispieldaten testbar.
CourseDetails parseCourse(
  Map<String, dynamic> json, {
  required String name,
  required List<String> osmIds,
}) {
  final elements = <String, Map<String, dynamic>>{};
  // Dieselbe Fläche kann mehrfach in der Antwort stehen, z. B. weil sie
  // im Platz *und* nahe am Rand liegt. Über "typ/id" doppelte entfernen.
  // Kaputte Einträge (keine Map, ohne Typ) überspringen statt abstürzen:
  // Die Daten kommen von fremden Servern.
  for (final e in json['elements'] as List? ?? const []) {
    if (e is Map<String, dynamic> && e['type'] is String) {
      elements['${e['type']}/${e['id']}'] = e;
    }
  }

  // 1. Umrisse der Plätze.
  final boundaries = <List<GeoPoint>>[
    for (final id in osmIds)
      if (elements[id] case final e?) ..._rings(e).take(1),
  ];

  // 2. Löcher, jedem Platz zugeordnet, in dessen Umriss der Abschlag liegt.
  final holesByLayout = List.generate(
    boundaries.length,
    (_) => <int, CourseHole>{},
  );
  final features = <MapFeature>[];
  for (final e in elements.values) {
    final tags = _tags(e['tags']);
    if (osmIds.contains('${e['type']}/${e['id']}')) continue;

    if (tags['golf'] == 'hole') {
      final hole = _hole(e, tags);
      if (hole == null || boundaries.isEmpty) continue;
      var index = boundaries.indexWhere((b) => containsPoint(b, hole.tee));
      if (index < 0) {
        index = boundaries.indexWhere((b) => containsPoint(b, hole.green));
      }
      if (index < 0) index = 0;
      // Gibt es die Nummer schon, behalten wir das erste Loch.
      holesByLayout[index].putIfAbsent(hole.number, () => hole);
      continue;
    }

    final kind = _kind(tags);
    if (kind == null) continue;
    final rings = _rings(e);
    if (rings.isEmpty) continue;
    features.add(MapFeature(kind: kind, rings: rings));
  }
  features.sort((a, b) => a.kind.index.compareTo(b.kind.index));

  final layouts =
      <CourseLayout>[
          for (final (i, boundary) in boundaries.indexed)
            CourseLayout(
              name: name,
              boundary: boundary,
              holes: holesByLayout[i].values.toList()
                ..sort((a, b) => a.number.compareTo(b.number)),
            ),
        ]
        // Plätze ohne ein einziges Loch (z. B. reine Übungsflächen) weglassen,
        // grosse Plätze zuerst.
        ..removeWhere((l) => l.holes.isEmpty)
        ..sort((a, b) => b.expectedHoles.compareTo(a.expectedHoles));

  return CourseDetails(
    name: name,
    layouts: _nameLayouts(name, layouts),
    features: features,
  );
}

/// Mehrere Plätze bekommen unterscheidbare Namen: "18 Loch", "9 Loch".
List<CourseLayout> _nameLayouts(String name, List<CourseLayout> layouts) {
  if (layouts.length < 2) return layouts;
  final counts = <int, int>{};
  for (final l in layouts) {
    counts.update(l.expectedHoles, (c) => c + 1, ifAbsent: () => 1);
  }
  final seen = <int, int>{};
  return [
    for (final l in layouts)
      CourseLayout(
        name: counts[l.expectedHoles]! > 1
            ? '${l.expectedHoles} Loch (${seen.update(l.expectedHoles, (c) => c + 1, ifAbsent: () => 1)})'
            : '${l.expectedHoles} Loch',
        boundary: l.boundary,
        holes: l.holes,
      ),
  ];
}

CourseHole? _hole(Map<String, dynamic> e, Map<String, String> tags) {
  final number = int.tryParse(tags['ref'] ?? '');
  final line = _points(e['geometry']);
  if (number == null || number < 1 || number > 18 || line.length < 2) {
    return null;
  }
  return CourseHole(
    number: number,
    // Unsinnige Werte (Par 0, Par 20, Handicap 99) gelten als unbekannt:
    // Lieber fragt die App nach, als eine unmögliche Runde zu starten.
    par: _inRange(int.tryParse(tags['par'] ?? ''), 3, 6),
    handicap: _inRange(int.tryParse(tags['handicap'] ?? ''), 1, 18),
    line: line,
  );
}

int? _inRange(int? value, int min, int max) =>
    value != null && value >= min && value <= max ? value : null;

/// Welche Art von Kartenelement beschreiben die Tags? null = nicht zeichnen.
FeatureKind? _kind(Map<String, String> tags) {
  switch (tags['golf']) {
    case 'fairway':
      return FeatureKind.fairway;
    case 'green':
      return FeatureKind.green;
    case 'tee':
      return FeatureKind.tee;
    case 'bunker':
      return FeatureKind.bunker;
    case 'rough':
      return FeatureKind.rough;
    case 'water_hazard' || 'lateral_water_hazard':
      return FeatureKind.water;
    case 'out_of_bounds':
      return FeatureKind.outOfBounds;
    case 'driving_range':
      return FeatureKind.drivingRange;
    case 'cartpath' || 'path':
      return FeatureKind.path;
    case 'clubhouse':
      return FeatureKind.building;
    case 'pin':
      return FeatureKind.pin;
  }
  if (tags.containsKey('building')) return FeatureKind.building;
  switch (tags['natural']) {
    case 'water':
      return FeatureKind.water;
    case 'wetland' || 'reedbed':
      return FeatureKind.wetland;
    case 'wood':
      return FeatureKind.woods;
    case 'scrub' || 'heath':
      return FeatureKind.scrub;
    case 'tree':
      return FeatureKind.tree;
    case 'tree_row':
      return FeatureKind.treeRow;
  }
  switch (tags['landuse']) {
    case 'forest':
      return FeatureKind.woods;
    case 'reservoir' || 'basin':
      return FeatureKind.water;
  }
  if (tags.containsKey('waterway')) {
    // Fläche eines Flusses (riverbank) ist Wasser, sonst eine Linie.
    return tags['waterway'] == 'riverbank'
        ? FeatureKind.water
        : FeatureKind.stream;
  }
  if (tags['highway'] case final highway?) {
    const small = {
      'path', 'footway', 'track', 'cycleway', 'bridleway', 'steps', //
      'service', 'pedestrian',
    };
    return small.contains(highway) ? FeatureKind.path : FeatureKind.road;
  }
  return null;
}

/// Tags als Text-Map. Werte, die kein Text sind, fallen weg.
Map<String, String> _tags(Object? raw) => {
  if (raw is Map)
    for (final MapEntry(:key, :value) in raw.entries)
      if (key is String && value is String) key: value,
};

/// Ein Punkt aus {"lat": …, "lon": …}, oder null, wenn etwas fehlt.
GeoPoint? _point(Object? p) => switch (p) {
  {'lat': final num lat, 'lon': final num lon} => GeoPoint(
    lat.toDouble(),
    lon.toDouble(),
  ),
  _ => null,
};

List<GeoPoint> _points(Object? geometry) => [
  if (geometry is List)
    // `?ausdruck`: nur einfügen, wenn nicht null.
    for (final p in geometry) ?_point(p),
];

/// Koordinaten eines Elements als Ringe.
List<List<GeoPoint>> _rings(Map<String, dynamic> e) {
  switch (e['type']) {
    case 'node':
      return [
        if (_point(e) case final point?) [point],
      ];
    case 'way':
      final points = _points(e['geometry']);
      return points.isEmpty ? const [] : [points];
    case 'relation':
      // Multipolygon: Rand besteht aus mehreren Wegen ("members").
      // Aussenränder zuerst, dann innere Ränder (Löcher).
      final members = [
        if (e['members'] case final List list)
          for (final m in list)
            if (m is Map && m['type'] == 'way') m,
      ];
      List<List<GeoPoint>> role(String r) => joinSegments([
        for (final m in members)
          if (m['role'] == r) _points(m['geometry']),
      ]);
      return [...role('outer'), ...role('inner')];
  }
  return const [];
}

/// Fügt Wegstücke zu Ringen zusammen.
///
/// In OSM ist der Rand einer grossen Fläche (z. B. eines Waldes) oft auf
/// mehrere Wege verteilt. Wir hängen Stücke aneinander, deren Enden sich
/// berühren, und drehen ein Stück um, wenn es falsch herum liegt.
List<List<GeoPoint>> joinSegments(List<List<GeoPoint>> segments) {
  final open = [
    for (final s in segments)
      if (s.length > 1) [...s],
  ];
  final rings = <List<GeoPoint>>[];
  while (open.isNotEmpty) {
    final ring = open.removeAt(0);
    var extended = true;
    while (ring.first != ring.last && extended) {
      extended = false;
      for (var i = 0; i < open.length; i++) {
        final s = open[i];
        if (s.first == ring.last) {
          ring.addAll(s.skip(1));
        } else if (s.last == ring.last) {
          ring.addAll(s.reversed.skip(1));
        } else if (s.last == ring.first) {
          ring.insertAll(0, s.take(s.length - 1));
        } else if (s.first == ring.first) {
          ring.insertAll(0, s.reversed.take(s.length - 1));
        } else {
          continue;
        }
        open.removeAt(i);
        extended = true;
        break;
      }
    }
    rings.add(ring);
  }
  return rings;
}
