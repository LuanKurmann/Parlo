import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/club_repository.dart';
import '../data/course_catalog.dart';
import '../tracker/ble_tracker.dart';
import '../tracker/tracker_course.dart';
import '../tracker/tracker_sync.dart';
import '../data/course_repository.dart';
import '../data/profile_repository.dart';
import '../data/round_repository.dart';
import '../data/settings_repository.dart';
import '../models/club.dart';
import '../models/club_distances.dart';
import '../models/course.dart';
import '../models/course_summary.dart';
import '../models/fairway_check.dart';
import '../models/geo_point.dart';
import '../models/green.dart';
import '../models/hole_score.dart';
import '../models/penalty.dart';
import '../models/profile.dart';
import '../models/progress.dart';
import '../models/round.dart';
import '../models/round_start.dart';
import '../models/settings.dart';
import '../services/aerial_tiles.dart';
import '../services/location_service.dart';
import '../theme/app_colors.dart';
import 'bag_screen.dart';
import 'course_detail_screen.dart';
import 'courses_screen.dart';
import 'hole_review_screen.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'profile_screen.dart';
import 'round_detail_screen.dart';
import 'round_screen.dart';
import 'rounds_screen.dart';
import 'settings_screen.dart';
import 'start_round_screen.dart';
import 'stats_screen.dart';
import 'summary_screen.dart';

/// Der Rahmen der App: die vier Tabs und die Tab-Leiste unten.
///
/// Hier liegen auch die Daten, die mehrere Bildschirme brauchen:
/// die gespielten Runden und eine pausierte Runde. Das nennt man
/// "State nach oben heben" (lifting state up): Der gemeinsame Zustand wohnt
/// beim nächsten gemeinsamen Eltern-Widget und wird nach unten weitergegeben.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repository,
    required this.profileRepository,
    required this.settingsRepository,
    required this.courseRepository,
    required this.clubRepository,
    this.tileSource,
    this.onAnimationsChanged,
    this.deleteAllData,
    this.locationService,
    this.catalog,
    this.today,
    this.trackerBluetooth,
  });

  /// Speichert und lädt Runden (Datenbank).
  final RoundRepository repository;

  /// Speichert und lädt Name und Handicap.
  final ProfileRepository profileRepository;

  /// Speichert und lädt die Einstellungen (z. B. Meter/Yards).
  final SettingsRepository settingsRepository;

  /// Plätze aus OpenStreetMap, einmal geladen und gespeichert.
  final CourseRepository courseRepository;

  /// Bag und eigene Schläger.
  final ClubRepository clubRepository;

  /// Woher die Luftbild-Kacheln kommen. null = swisstopo (Tests setzen
  /// eine Attrappe, damit nichts ins Internet geht).
  final TileSource? tileSource;

  /// Meldet die Einstellung "Animationen" an ParloApp (beim Laden und bei
  /// jeder Änderung).
  final ValueChanged<bool>? onAnimationsChanged;

  /// "Alle Daten löschen" (leert die Datenbank). null = kein Eintrag in
  /// den Einstellungen.
  final Future<void> Function()? deleteAllData;

  /// Standort. null = echtes GPS.
  final LocationService? locationService;

  /// Liste der Schweizer Golfplätze. null = die mitgelieferte Datei.
  final CourseCatalog? catalog;

  /// Nur für Tests: festes "heute" statt der aktuellen Zeit.
  final DateTime? today;

  /// ESP-Tracker (nur Debug-Versionen): Fertige Runden holt die App
  /// automatisch, solange sie offen ist. null = kein Tracker.
  final TrackerBluetooth? trackerBluetooth;

  @override
  State<AppShell> createState() => _AppShellState();
}

// WidgetsBindingObserver: meldet, wenn die App in den Hintergrund geht
// oder zurückkommt (für das Abholen der Tracker-Runden).
class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  static const _homeTab = 0, _coursesTab = 1, _statsTab = 2, _profileTab = 3;

  int _tab = _homeTab;

  /// true, bis die Runden aus der Datenbank geladen sind.
  bool _loading = true;

  /// Gespielte Runden, neueste zuerst. Eine Kopie der Datenbank im Speicher,
  /// damit die Bildschirme nicht bei jedem Zeichnen neu laden müssen.
  List<Round> _rounds = [];

  /// Pausierte Runde und auf welchem Loch sie steht (null = keine).
  Round? _pausedRound;
  int _pausedHole = 0;

  /// Name und Handicap; null, solange das Onboarding nicht fertig ist.
  Profile? _profile;

  Settings _settings = const Settings();

  /// Luftbild-Kacheln. Einmal für die ganze App, damit geladene Kacheln
  /// von Loch zu Loch und Runde zu Runde im Speicher bleiben.
  late final AerialTiles _aerialTiles = AerialTiles(
    widget.tileSource ?? SwisstopoTileSource(),
  );
  List<Club> _bag = Club.standard;
  List<Club> _customClubs = [];

  /// Alle Plätze für den Tab "Plätze".
  List<CourseSummary> _courses = [];

  late final LocationService _location =
      widget.locationService ?? GeolocatorLocationService();
  LocationAccess? _locationAccess;

  /// Letzte bekannte Position (für "Plätze in der Nähe").
  GeoPoint? _position;

  DateTime get _now => widget.today ?? DateTime.now();

  RoundRepository get _repo => widget.repository;

  /// initState läuft genau einmal, wenn das Widget entsteht.
  /// Hier starten wir das Laden. initState selbst darf nicht `async` sein,
  /// deshalb steckt das Laden in einer eigenen Methode.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    // Gibt die Kachelbilder im Speicher frei.
    _aerialTiles.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rounds = await _repo.loadFinishedRounds();
    final paused = await _repo.loadPausedRound();
    final profile = await widget.profileRepository.load();
    final settings = await widget.settingsRepository.load();
    final courses = await (widget.catalog ?? CourseCatalog()).load();
    final bag = await widget.clubRepository.loadBag();
    final customClubs = await widget.clubRepository.loadCustom();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _settings = settings;
      _courses = courses;
      _bag = bag;
      _customClubs = customClubs;
      _rounds = rounds;
      _pausedRound = paused?.round;
      _pausedHole = paused?.holeIndex ?? 0;
      _loading = false;
    });
    widget.onAnimationsChanged?.call(settings.animations);
    _startTrackerSync();
    await _checkLocation();
  }

  // ---------------------------------------------------------------------
  // Runden vom ESP-Tracker
  // ---------------------------------------------------------------------

  late final TrackerRoundSync? _trackerSync = widget.trackerBluetooth == null
      ? null
      : TrackerRoundSync(
          bluetooth: widget.trackerBluetooth!,
          prepareRound: _completeTrackerRound,
          clubFor: (key) =>
              Club.standardByKey(key) ??
              _customClubs.where((c) => c.key == key).firstOrNull ??
              Club.unknown(key),
          save: _saveTrackerRound,
        );
  Timer? _syncTimer;

  /// Gleich einmal und dann jede Minute nachsehen, solange die App vorne ist.
  void _startTrackerSync() {
    if (_trackerSync == null) return;
    _syncTimer?.cancel();
    unawaited(_trackerSync.runOnce());
    _syncTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(_trackerSync.runOnce()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_loading) _startTrackerSync();
    } else if (state == AppLifecycleState.paused) {
      _syncTimer?.cancel(); // im Hintergrund kein Bluetooth
    }
  }

  /// Name und Längen aus den Platzdaten der App (der Tracker kennt nur
  /// ASCII und Luftlinien).
  Future<Round> _completeTrackerRound(Round round) async {
    final summary = _courses
        .where((c) => CourseRepository.keyFor(c.osmIds) == round.courseKey)
        .firstOrNull;
    if (summary == null) return round;
    try {
      final details = await widget.courseRepository.details(
        name: summary.name,
        osmIds: summary.osmIds,
      );
      final layout = details.layouts
          .where((l) => l.name == round.layoutName)
          .firstOrNull;
      if (layout == null) return round;
      return Round(
        courseName: details.layouts.length > 1
            ? '${summary.name} · ${layout.name}'
            : summary.name,
        courseKey: round.courseKey,
        layoutName: round.layoutName,
        date: round.date,
        fromTracker: true,
        holes: [
          for (final hole in round.holes)
            HoleScore(
              number: hole.number,
              par: hole.par,
              lengthMeters:
                  layout.hole(hole.number)?.lengthMeters ?? hole.lengthMeters,
              strokes: hole.strokes,
              putts: hole.putts,
              shots: hole.shots,
              fairway: _trackerFairway(details, layout, hole),
            ),
        ],
      );
    } catch (_) {
      return round; // offline o. Ä.: Namen vom Tracker behalten
    }
  }

  /// Fairway wie in der App: Wo ist der Abschlag gelandet? (Nur Par 4/5
  /// und nur, wenn OSM dort ein Fairway kennt.)
  Fairway? _trackerFairway(
    CourseDetails course,
    CourseLayout layout,
    HoleScore hole,
  ) {
    final mapHole = layout.hole(hole.number);
    if (!hole.hasFairway || mapHole == null || hole.shots.isEmpty) return null;
    return fairwayFor(mapHole, hole.shots.first.to, course.features);
  }

  Future<void> _saveTrackerRound(Round round) async {
    // Schon da (z. B. "übertragen" ging beim letzten Mal verloren)?
    final known = _rounds.any(
      (r) =>
          r.fromTracker &&
          r.date == round.date &&
          r.courseKey == round.courseKey &&
          r.totalStrokes == round.totalStrokes,
    );
    if (known) return;
    await _repo.saveFinishedRound(round);
    if (!mounted) return;
    setState(() {
      _rounds = [..._rounds, round]
        ..sort((a, b) => b.date.compareTo(a.date)); // neueste zuerst
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text('Runde vom Tracker übernommen: ${round.courseName}'),
      ),
    );
  }

  /// Nur nachsehen, ob der Standort erlaubt ist (kein Dialog). Wenn ja,
  /// gleich die Position holen.
  Future<void> _checkLocation() async {
    final access = await _location.checkAccess();
    if (!mounted) return;
    setState(() => _locationAccess = access);
    if (access == LocationAccess.granted) await _updatePosition();
  }

  /// "Standort freigeben": zeigt den System-Dialog.
  Future<void> _requestLocation() async {
    final access = await _location.requestAccess();
    if (!mounted) return;
    setState(() => _locationAccess = access);
    if (access == LocationAccess.granted) await _updatePosition();
  }

  Future<void> _updatePosition() async {
    final position = await _location.currentPosition();
    if (!mounted || position == null) return;
    setState(() => _position = position);
  }

  void _finishOnboarding(Profile profile) => _saveProfile(profile);

  void _saveProfile(Profile profile) {
    setState(() => _profile = profile);
    unawaited(widget.profileRepository.save(profile));
  }

  void _selectTab(int index) {
    setState(() => _tab = index);
    // Beim Öffnen von "Plätze" die Position auffrischen (man könnte
    // inzwischen woanders sein).
    if (index == _coursesTab && _locationAccess == LocationAccess.granted) {
      unawaited(_updatePosition());
    }
  }

  /// "Neue Runde" auf Home: Wieder auf dem letzten Platz oder einen
  /// anderen wählen. Wurde noch nie auf einem echten Platz gespielt, geht
  /// es direkt zum Tab "Plätze".
  Future<void> _startNewRound() async {
    if (!await _replacePausedRound()) return;
    final last = await _lastCourse();
    // Nach einem `await` kann der Bildschirm schon weg sein. `mounted`
    // prüft, ob dieses Widget noch angezeigt wird.
    if (!mounted) return;
    if (last == null) {
      _selectTab(_coursesTab);
      return;
    }
    final (summary, course, layoutName) = last;
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => StartRoundScreen(
          courseName: summary.name,
          place: summary.place,
          course: course,
          initialLayout: layoutName,
          initialSelection: _holeSelection,
          onStart: (layout, selection) =>
              _startOnCourse(summary, course, layout, selection),
          onChooseOther: () {
            navigator.pop();
            _selectTab(_coursesTab);
          },
        ),
      ),
    );
  }

  /// Gibt es eine pausierte Runde, erst fragen, ob sie verworfen werden
  /// soll. true = es darf eine neue Runde starten.
  Future<bool> _replacePausedRound() async {
    if (_pausedRound == null) return true;
    final discard = await _confirmDiscard();
    if (!discard || !mounted) return false;
    setState(() => _pausedRound = null);
    unawaited(_repo.clearPausedRound());
    return true;
  }

  /// Anlage der letzten Runde auf einem echten Platz, oder null.
  /// Gibt (Listeneintrag, Details, Name des Platzes) zurück.
  Future<(CourseSummary, CourseDetails, String?)?> _lastCourse() async {
    final last = _rounds.where((r) => r.courseKey != null).firstOrNull;
    if (last == null) return null;
    final osmIds = last.courseKey!.split(',');
    final course = await widget.courseRepository.loadSaved(osmIds);
    if (course == null || course.layouts.isEmpty) return null;
    final summary =
        _courses
            .where((c) => CourseRepository.keyFor(c.osmIds) == last.courseKey)
            .firstOrNull ??
        CourseSummary(
          name: course.name,
          place: '',
          latitude: 0,
          longitude: 0,
          osmIds: osmIds,
        );
    return (summary, course, last.layoutName);
  }

  /// Startet eine Runde auf einem Platz. Schliesst vorher alle offenen
  /// Bildschirme (z. B. Platz-Detail), damit "Pause" und "Fertig" danach
  /// wieder auf Home landen.
  Future<void> _startOnCourse(
    CourseSummary summary,
    CourseDetails course,
    CourseLayout layout,
    HoleSelection selection,
  ) async {
    if (!await _replacePausedRound()) return;
    if (!mounted) return;
    final round = startRound(
      courseName: summary.name,
      courseKey: CourseRepository.keyFor(summary.osmIds),
      course: course,
      layout: layout,
      selection: selection,
      date: _now,
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _tab = _homeTab);
    // Sofort speichern, nicht erst bei der ersten Eingabe: Wird die App
    // gleich nach dem Start beendet, ist die Runde trotzdem noch da.
    _keepPaused(round, 0);
    await _openRound(round, 0);
  }

  void _resumeRound() => unawaited(_openRound(_pausedRound!, _pausedHole));

  /// Öffnet die Runde als eigenen Bildschirm über den Tabs.
  /// Ablauf: Runde -> (Pause -> zurück hierher)
  ///             oder -> Zusammenfassung -> "Fertig" -> zurück hierher.
  Future<void> _openRound(Round round, int holeIndex) async {
    final map = await _courseFor(round);
    final greens = map == null
        ? const <int, Green>{}
        : greensFor(map.$1, map.$2);
    final positions = greens.isEmpty ? null : await _positionsForRound();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => RoundScreen(
          round: round,
          initialHoleIndex: holeIndex,
          distanceUnit: _settings.distanceUnit,
          bag: _bag,
          clubDistances: clubDistances(_rounds, _bag),
          greens: greens,
          positions: positions,
          course: map?.$1,
          layout: map?.$2,
          startWithMap: _settings.startWithMap,
          aerialTiles: _aerialTiles,
          startWithAerial: _settings.aerial,
          onAerialChanged: (aerial) =>
              _saveSettings(_settings.copyWith(aerial: aerial)),
          onViewChanged: (showMap) =>
              _saveSettings(_settings.copyWith(startWithMap: showMap)),
          // Jede Änderung sofort als "pausierte Runde" speichern. Wird die
          // App unerwartet beendet, kann man beim nächsten Start fortsetzen.
          onChanged: _keepPaused,
          onPause: (round, holeIndex) {
            _keepPaused(round, holeIndex);
            navigator.pop();
          },
          onFinish: (round) {
            // Belohnung berechnen, bevor die Runde in _rounds landet:
            // _rounds enthält hier noch nur die früheren Runden.
            final reward = RoundReward.of(round, earlier: _rounds);
            setState(() {
              _rounds = [round, ..._rounds];
              _pausedRound = null;
            });
            unawaited(_repo.saveFinishedRound(round));
            navigator.pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => SummaryScreen(
                  round: round,
                  reward: reward,
                  onDone: navigator.pop,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Gespeicherter Platz und Layout der Runde, für Grüns und Karte. null
  /// bei Runden auf dem Demo-Platz oder wenn der Platz nicht (mehr)
  /// gespeichert ist.
  Future<(CourseDetails, CourseLayout)?> _courseFor(Round round) async {
    final key = round.courseKey;
    if (key == null) return null;
    final course = await widget.courseRepository.loadSaved(key.split(','));
    final layout = course?.layouts
        .where((l) => l.name == round.layoutName)
        .firstOrNull;
    if (course == null || layout == null) return null;
    return (course, layout);
  }

  /// GPS für die Runde. Fragt einmal nach der Erlaubnis, wenn das noch
  /// nie passiert ist. null = kein Standort.
  Future<Stream<GeoPoint>?> _positionsForRound() async {
    if (_locationAccess == LocationAccess.denied) await _requestLocation();
    return _locationAccess == LocationAccess.granted
        ? _location.positions()
        : null;
  }

  /// "Meine Runden" als eigener Bildschirm über den Tabs.
  void _openRounds() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoundsScreen(
          rounds: _rounds,
          today: _now,
          onOpenRound: _openRoundDetail,
        ),
      ),
    );
  }

  void _openRoundDetail(Round round) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoundDetailScreen(
          round: round,
          today: _now,
          distanceUnit: _settings.distanceUnit,
          onOpenHole: (index) => _openHoleReview(round, index),
        ),
      ),
    );
  }

  /// Rückblick auf ein Loch: Karte mit allen Schlägen und Spielverlauf.
  Future<void> _openHoleReview(Round round, int index) async {
    final map = await _courseForReview(round);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HoleReviewScreen(
          round: round,
          initialIndex: index,
          course: map?.$1,
          layout: map?.$2,
          unit: _settings.distanceUnit,
          aerialTiles: _aerialTiles,
          startWithAerial: _settings.aerial,
          onAerialChanged: (aerial) =>
              _saveSettings(_settings.copyWith(aerial: aerial)),
        ),
      ),
    );
  }

  /// Platz einer gespielten Runde: gespeichert, sonst mitgeliefert, sonst
  /// aus OSM. null, wenn das nicht klappt (z. B. offline) oder die Runde
  /// auf dem Demo-Platz war.
  Future<(CourseDetails, CourseLayout)?> _courseForReview(Round round) async {
    final key = round.courseKey;
    if (key == null) return null;
    final summary = _courses
        .where((c) => CourseRepository.keyFor(c.osmIds) == key)
        .firstOrNull;
    CourseDetails? course;
    try {
      course = summary == null
          ? await widget.courseRepository.loadSaved(key.split(','))
          : await widget.courseRepository.details(
              name: summary.name,
              osmIds: summary.osmIds,
            );
    } catch (_) {
      course = null;
    }
    final layout = course?.layouts
        .where((l) => l.name == round.layoutName)
        .firstOrNull;
    if (course == null || layout == null) return null;
    return (course, layout);
  }

  /// Platz-Detail als eigener Bildschirm über den Tabs.
  void _openCourse(CourseSummary summary) {
    final repo = widget.courseRepository;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CourseDetailScreen(
          summary: summary,
          distanceUnit: _settings.distanceUnit,
          initialSelection: _holeSelection,
          aerialTiles: _aerialTiles,
          aerial: _settings.aerial,
          onAerialChanged: (aerial) =>
              _saveSettings(_settings.copyWith(aerial: aerial)),
          load: () => repo.details(name: summary.name, osmIds: summary.osmIds),
          reload: () => repo.reload(name: summary.name, osmIds: summary.osmIds),
          onSave: (course) => unawaited(repo.save(summary.osmIds, course)),
          onStartRound: (course, layout, selection) =>
              _startOnCourse(summary, course, layout, selection),
        ),
      ),
    );
  }

  void _openBag() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BagScreen(
          bag: _bag,
          customClubs: _customClubs,
          distanceUnit: _settings.distanceUnit,
          onBagChanged: (bag) {
            setState(() => _bag = bag);
            unawaited(widget.clubRepository.saveBag(bag));
          },
          onAddCustom: (name, meters) async {
            final club = await widget.clubRepository.addCustom(name, meters);
            setState(() => _customClubs = [..._customClubs, club]);
            return club;
          },
          onDeleteCustom: (club) async {
            await widget.clubRepository.deleteCustom(club);
            setState(() {
              _customClubs = [..._customClubs]..remove(club);
              _bag = [..._bag]..remove(club);
            });
          },
        ),
      ),
    );
  }

  /// Vorwahl der Löcher auf 18-Loch-Plätzen, aus der Einstellung.
  HoleSelection get _holeSelection =>
      _settings.nineHoles ? HoleSelection.front : HoleSelection.all;

  void _saveSettings(Settings settings) {
    setState(() => _settings = settings);
    widget.onAnimationsChanged?.call(settings.animations);
    unawaited(widget.settingsRepository.save(settings));
  }

  /// Einführung nochmals zeigen, mit dem heutigen Profil vorausgefüllt.
  /// Ersetzt den Einstellungs-Bildschirm: Der hätte sonst beim Zurückkehren
  /// noch den alten Namen im Feld.
  void _replayOnboarding() {
    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OnboardingScreen(
          initialProfile: _profile,
          onDone: (profile) {
            _saveProfile(profile);
            navigator.pop();
          },
        ),
      ),
    );
  }

  /// Löscht alles und startet neu wie nach der Installation: Alle
  /// Bildschirme schliessen, dann laden. Ohne Profil zeigt die App die
  /// Einführung.
  Future<void> _deleteAllData() async {
    await widget.deleteAllData!();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _loading = true;
      _tab = _homeTab;
    });
    await _load();
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: _settings,
          onChanged: _saveSettings,
          profile: _profile ?? const Profile(),
          onProfileChanged: _saveProfile,
          onReplayOnboarding: _replayOnboarding,
          onDeleteAllData: widget.deleteAllData == null ? null : _deleteAllData,
          // Nur in Debug-Versionen gebraucht (versteckter Tracker-Bereich)
          trackerCourses: kDebugMode
              ? TrackerCourseSource(
                  courses: _courses,
                  clubs: [
                    for (final d in clubDistances(_rounds, _bag))
                      if (_bag.contains(d.club)) d,
                  ],
                  load: (summary) => widget.courseRepository.details(
                    name: summary.name,
                    osmIds: summary.osmIds,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  /// Merkt sich die laufende Runde im Speicher und in der Datenbank.
  void _keepPaused(Round round, int holeIndex) {
    setState(() {
      _pausedRound = round;
      _pausedHole = holeIndex;
    });
    // Speichern läuft im Hintergrund weiter. `unawaited` sagt bewusst:
    // Wir warten nicht darauf, die Oberfläche reagiert sofort.
    // Drift führt die Speichervorgänge der Reihe nach aus, deshalb gewinnt
    // immer der neueste Stand.
    unawaited(_repo.savePausedRound(round, holeIndex));
  }

  /// Dialog "Pausierte Runde verwerfen?". Gibt true zurück bei "Verwerfen".
  Future<bool> _confirmDiscard() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pausierte Runde verwerfen?'),
        content: const Text(
          'Du hast noch eine laufende Runde. Wenn du neu startest, '
          'geht sie verloren.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Verwerfen'),
          ),
        ],
      ),
    );
    // Tippt man neben den Dialog, kommt null zurück: wie "Abbrechen".
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_profile == null) {
      return OnboardingScreen(onDone: _finishOnboarding);
    }

    return Scaffold(
      // Inhalt läuft hinter der schwebenden Tab-Leiste weiter.
      extendBody: true,
      // IndexedStack zeigt nur einen Tab, behält aber alle im Speicher.
      // So bleibt z. B. die Scroll-Position erhalten, wenn man zurückkommt.
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            today: _now,
            name: _profile!.name,
            pausedRound: _pausedRound,
            pausedHole: _pausedHole,
            lastRound: _rounds.firstOrNull,
            onStartRound: _startNewRound,
            onResumeRound: _resumeRound,
            onOpenStats: () => _selectTab(_statsTab),
            onOpenBadges: () => _selectTab(_profileTab),
            onOpenRounds: _openRounds,
            onOpenRound: _openRoundDetail,
          ),
          CoursesScreen(
            courses: _courses,
            onOpenCourse: _openCourse,
            position: _position,
            locationAccess: _locationAccess,
            onRequestLocation: _requestLocation,
            onOpenLocationSettings: _location.openSettings,
            distanceUnit: _settings.distanceUnit,
          ),
          StatsScreen(
            rounds: _rounds,
            today: _now,
            bag: _bag,
            distanceUnit: _settings.distanceUnit,
          ),
          ProfileScreen(
            profile: _profile!,
            rounds: _rounds,
            onOpenRounds: _openRounds,
            onOpenSettings: _openSettings,
            onOpenBag: _openBag,
            bagCount: _bag.length,
          ),
        ],
      ),
      bottomNavigationBar: _TabBar(selected: _tab, onSelect: _selectTab),
    );
  }
}

/// Weisse, schwebende Tab-Leiste wie im Prototyp.
class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.place_rounded, 'Plätze'),
    (Icons.bar_chart_rounded, 'Statistik'),
    (Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(32),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F0F1F17),
              offset: Offset(0, 2),
              blurRadius: 4,
            ),
            BoxShadow(
              color: Color(0x4D0F1F17),
              offset: Offset(0, 18),
              blurRadius: 36,
              spreadRadius: -14,
            ),
          ],
        ),
        child: Row(
          children: [
            for (final (index, (icon, label)) in _items.indexed)
              Expanded(
                child: _TabButton(
                  icon: icon,
                  label: label,
                  selected: index == selected,
                  onTap: () => onSelect(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.green : AppColors.textSubtle;

    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        // AnimatedContainer blendet die Hintergrundfarbe weich über.
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 58,
          decoration: BoxDecoration(
            color: selected ? AppColors.greenTint : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
