import 'dart:async';

import 'package:flutter/material.dart';

import '../data/club_repository.dart';
import '../data/course_catalog.dart';
import '../data/course_repository.dart';
import '../data/profile_repository.dart';
import '../data/round_repository.dart';
import '../data/settings_repository.dart';
import '../models/club.dart';
import '../models/club_distances.dart';
import '../models/course.dart';
import '../models/course_summary.dart';
import '../models/course_tee.dart';
import '../models/geo_point.dart';
import '../models/green.dart';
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

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _homeTab = 0, _coursesTab = 1, _statsTab = 2, _profileTab = 3;

  int _tab = _homeTab;

  /// true, bis die Runden aus der Datenbank geladen sind.
  bool _loading = true;

  /// Laden ist gescheitert: Statt ewig zu laden, zeigt die App das und
  /// lässt es nochmals versuchen.
  bool _loadFailed = false;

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
    _load();
  }

  @override
  void dispose() {
    // Gibt die Kachelbilder im Speicher frei.
    _aerialTiles.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final List<Round> rounds;
    final PausedRound? paused;
    final Profile? profile;
    final Settings settings;
    final List<CourseSummary> courses;
    final List<Club> bag;
    final List<Club> customClubs;
    // Ein `final` ohne Wert darf genau einmal zugewiesen werden; Dart
    // prüft, dass es nach dem try sicher gesetzt ist.
    try {
      rounds = await _repo.loadFinishedRounds();
      paused = await _repo.loadPausedRound();
      profile = await widget.profileRepository.load();
      settings = await widget.settingsRepository.load();
      courses = await (widget.catalog ?? CourseCatalog()).load();
      bag = await widget.clubRepository.loadBag();
      customClubs = await widget.clubRepository.loadCustom();
    } catch (error) {
      // Z. B. eine Migration, die scheitert. Ohne das bliebe die
      // Ladeanzeige für immer stehen.
      debugPrint('Parlo: Laden gescheitert: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
      return;
    }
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
    await _checkLocation();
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
    _persist(widget.profileRepository.save(profile));
  }

  /// Speichert im Hintergrund: Die Oberfläche wartet nicht darauf.
  /// Klappt es nicht (z. B. Speicher voll), sagt die App das, statt die
  /// Änderung still zu verlieren.
  void _persist(Future<Object?> saving) {
    // `then` mit `onError`: fängt den Fehler ab und gibt ein
    // Future<void> zurück, egal was [saving] liefert.
    unawaited(
      saving.then(
        (_) {},
        onError: (Object error) {
          debugPrint('Parlo: Speichern gescheitert: $error');
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Speichern hat nicht geklappt. Ist der Speicher des '
                'Handys voll?',
              ),
            ),
          );
        },
      ),
    );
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
          initialTee: _lastTeeOn(CourseRepository.keyFor(summary.osmIds)),
          onStart: (layout, selection, tee) =>
              _startOnCourse(summary, course, layout, selection, tee: tee),
          onSaveCourse: (course) =>
              _persist(widget.courseRepository.save(summary.osmIds, course)),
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
    _persist(_repo.clearPausedRound());
    return true;
  }

  /// Anlage der letzten Runde auf einem echten Platz, oder null.
  /// Gibt (Listeneintrag, Details, Name des Platzes) zurück.
  Future<(CourseSummary, CourseDetails, String?)?> _lastCourse() async {
    final last = _rounds.where((r) => r.courseKey != null).firstOrNull;
    if (last == null) return null;
    final osmIds = last.courseKey!.split(',');
    final course = await widget.courseRepository.loadLocal(osmIds);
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

  /// Abschlag der letzten Runde auf der Anlage [courseKey], oder null.
  /// `_rounds` ist nach Datum sortiert, die neueste zuerst.
  String? _lastTeeOn(String courseKey) =>
      _rounds.where((r) => r.courseKey == courseKey).firstOrNull?.tee;

  /// Startet eine Runde auf einem Platz. Schliesst vorher alle offenen
  /// Bildschirme (z. B. Platz-Detail), damit "Pause" und "Fertig" danach
  /// wieder auf Home landen.
  Future<void> _startOnCourse(
    CourseSummary summary,
    CourseDetails course,
    CourseLayout layout,
    HoleSelection selection, {
    CourseTee? tee,
  }) async {
    if (!await _replacePausedRound()) return;
    if (!mounted) return;
    final round = startRound(
      tee: tee,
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
          tee: map?.$2.tee(round.tee),
          onTeeLearned: map == null
              ? null
              : (hole, at) => _persist(_learnTee(round, hole, at)),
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
            _persist(_repo.saveFinishedRound(round));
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
    final course = await widget.courseRepository.loadLocal(key.split(','));
    final layout = course?.layouts
        .where((l) => l.name == round.layoutName)
        .firstOrNull;
    if (course == null || layout == null) return null;
    return (course, layout);
  }

  /// Beim ersten Schlag auf Loch [hole] stand man bei [at] auf einem
  /// Abschlag: Für den Abschlag der Runde merken, damit die Karte nächstes
  /// Mal dort beginnt und die Länge stimmt. Ohne gewählten Abschlag gibt
  /// es nichts zu merken. Der Platz wird frisch geladen, damit eine
  /// frühere Änderung (z. B. Loch davor) nicht verloren geht.
  Future<void> _learnTee(Round round, int hole, GeoPoint at) async {
    final name = round.tee;
    final key = round.courseKey;
    if (name == null || key == null) return;
    final osmIds = key.split(',');
    final repo = widget.courseRepository;
    final course = await repo.loadLocal(osmIds);
    if (course == null) return;
    final index = course.layouts.indexWhere((l) => l.name == round.layoutName);
    if (index < 0) return;
    final layout = course.layouts[index];
    final tee = layout.tee(name);
    // Schon bekannte Lage (gelernt oder von Hand gesetzt) bleibt: Die
    // erste gelernte ist gut genug, und von Hand gesetzt gilt immer.
    if (tee == null || tee.positions.containsKey(hole)) return;
    await repo.save(
      osmIds,
      course.withLayout(
        index,
        layout.withTee(tee.withPosition(hole, at), oldName: tee.name),
      ),
    );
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
        ),
      ),
    );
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
          onSave: (course) => _persist(repo.save(summary.osmIds, course)),
          initialTee: _lastTeeOn(CourseRepository.keyFor(summary.osmIds)),
          onStartRound: (course, layout, selection, tee) =>
              _startOnCourse(summary, course, layout, selection, tee: tee),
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
            _persist(widget.clubRepository.saveBag(bag));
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
    _persist(widget.settingsRepository.save(settings));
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
    // Speichern läuft im Hintergrund weiter, die Oberfläche reagiert
    // sofort. Drift führt die Speichervorgänge der Reihe nach aus, deshalb
    // gewinnt immer der neueste Stand.
    _persist(_repo.savePausedRound(round, holeIndex));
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
    if (_loadFailed) {
      return _LoadFailed(
        onRetry: () {
          setState(() {
            _loadFailed = false;
            _loading = true;
          });
          _load();
        },
      );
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
            name: _profile!.firstName,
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

/// Statt ewiger Ladeanzeige: Laden hat nicht geklappt, nochmals versuchen.
class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Hoppla.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 10),
              const Text(
                'Parlo konnte deine Daten gerade nicht laden. '
                'Versuch es nochmals oder starte die App neu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Nochmals versuchen'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
