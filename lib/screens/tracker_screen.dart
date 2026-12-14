import 'dart:async';

import 'package:flutter/material.dart';

import '../data/course_repository.dart';
import '../models/course.dart';
import '../models/course_summary.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../tracker/ble_tracker.dart';
import '../tracker/bundled_firmware.dart';
import '../tracker/tracker_course.dart';
import '../tracker/tracker_protocol.dart';
import '../tracker/tracker_sync.dart';
import '../widgets/app_card.dart';
import '../widgets/circle_back_button.dart';

/// Versteckter Bildschirm (nur Debug-Versionen): ESP-Tracker suchen,
/// verbinden, Status sehen und die mitgelieferte Firmware aufspielen.
class TrackerScreen extends StatefulWidget {
  const TrackerScreen({
    super.key,
    this.bluetooth,
    this.loadFirmware,
    this.courses,
  });

  /// null = echtes Bluetooth.
  final TrackerBluetooth? bluetooth;

  /// null = Firmware aus den Assets der App.
  final Future<BundledFirmware> Function()? loadFirmware;

  /// Plätze zum Übertragen. null = kein Knopf "Platz übertragen".
  final TrackerCourseSource? courses;

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

enum _Phase { idle, searching, connecting, connected, updating }

class _TrackerScreenState extends State<TrackerScreen> {
  late final TrackerBluetooth _bluetooth =
      widget.bluetooth ?? BleTrackerBluetooth();

  _Phase _phase = _Phase.idle;

  final _found = <String, TrackerSighting>{};
  StreamSubscription<TrackerSighting>? _scan;

  TrackerLink? _link;
  TrackerSighting? _tracker;
  String? _trackerVersion;
  TrackerStatus? _status;
  StreamSubscription<TrackerStatus>? _statusSubscription;

  BundledFirmware? _firmware;
  double _progress = 0;

  /// Was gerade übertragen wird: "Update" (Firmware) oder "Platz".
  String _transferLabel = 'Update';
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    TrackerRoundSync.paused = true; // automatisches Abholen nicht dazwischen
    (widget.loadFirmware ?? BundledFirmware.load)().then(
      (firmware) {
        if (mounted) setState(() => _firmware = firmware);
      },
      onError: (Object _) {
        // Ohne mitgelieferte Firmware geht alles ausser dem Update
      },
    );
  }

  @override
  void dispose() {
    TrackerRoundSync.paused = false;
    _scan?.cancel();
    _statusSubscription?.cancel();
    _link?.disconnect();
    super.dispose();
  }

  void _say(String? message, {bool error = false}) => setState(() {
    _message = message;
    _messageIsError = error;
  });

  Future<void> _search() async {
    _say(null);
    if (!await _bluetooth.prepare()) {
      _say(
        'Bluetooth ist aus oder nicht erlaubt. In den Einstellungen des '
        'Handys einschalten.',
        error: true,
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _found.clear();
      _phase = _Phase.searching;
    });
    _scan = _bluetooth.scan().listen(
      (tracker) => setState(() => _found[tracker.id] = tracker),
      onError: (Object e) {
        _stopSearch();
        _say('Suche fehlgeschlagen: $e', error: true);
      },
    );
    // Nicht ewig suchen: frisst Akku
    Future<void>.delayed(const Duration(seconds: 20), () {
      if (mounted && _phase == _Phase.searching) _stopSearch();
    });
  }

  void _stopSearch() {
    _scan?.cancel();
    _scan = null;
    if (mounted && _phase == _Phase.searching) {
      setState(() => _phase = _Phase.idle);
    }
  }

  Future<void> _connect(TrackerSighting tracker) async {
    _stopSearch();
    setState(() {
      _phase = _Phase.connecting;
      _tracker = tracker;
    });
    _say(null);
    try {
      final link = await _bluetooth.connect(tracker);
      final version = parseFirmwareVersion(await link.readInfo());
      if (!mounted) {
        await link.disconnect();
        return;
      }
      _link = link;
      _statusSubscription = link.status.listen(
        (status) => setState(() => _status = status),
        onError: (Object _) {}, // eine kaputte Meldung: nächste abwarten
      );
      link.disconnected.then((_) {
        if (mounted && identical(_link, link)) _lost();
      });
      setState(() {
        _trackerVersion = version;
        _phase = _Phase.connected;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      _say('Verbinden fehlgeschlagen: $e', error: true);
    }
  }

  void _lost() {
    final updating = _phase == _Phase.updating;
    _reset();
    if (!updating) _say('Verbindung getrennt.', error: true);
  }

  void _reset() {
    _statusSubscription?.cancel();
    _statusSubscription = null;
    _link = null;
    setState(() {
      _phase = _Phase.idle;
      _status = null;
      _trackerVersion = null;
    });
  }

  Future<void> _disconnect() async {
    final link = _link;
    _reset();
    await link?.disconnect();
  }

  Future<void> _update() async {
    final link = _link, firmware = _firmware;
    if (link == null || firmware == null) return;
    setState(() {
      _phase = _Phase.updating;
      _progress = 0;
      _transferLabel = 'Update';
    });
    _say(null);
    final started = DateTime.now();
    try {
      await FirmwareUpdater().run(
        link,
        firmware.bytes,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      final seconds = DateTime.now().difference(started).inSeconds;
      // Der Tracker startet jetzt neu und trennt die Verbindung
      final dropped = _link;
      _reset();
      await dropped?.disconnect();
      _say(
        'Firmware ${firmware.version} aufgespielt ($seconds s). Der Tracker '
        'startet neu, danach wieder suchen.',
      );
    } catch (e) {
      if (!mounted) return;
      if (_link != null) setState(() => _phase = _Phase.connected);
      _say('$e. Die alte Firmware läuft weiter.', error: true);
    }
  }

  /// Platz wählen, laden und an den Tracker schicken.
  Future<void> _sendCourse() async {
    final source = widget.courses;
    if (source == null || _link == null) return;
    final summary = await Navigator.of(context).push<CourseSummary>(
      MaterialPageRoute(
        builder: (_) => _CoursePickerScreen(courses: source.courses),
      ),
    );
    if (summary == null || !mounted) return;
    _say('${summary.name} wird geladen …');
    final CourseDetails details;
    try {
      details = await source.load(summary);
    } catch (e) {
      _say('Platz konnte nicht geladen werden: $e', error: true);
      return;
    }
    if (!mounted) return;
    final layouts = [
      for (final layout in details.layouts)
        if (layout.holes.any((h) => h.hasLine)) layout,
    ];
    if (layouts.isEmpty) {
      _say(
        'Für ${summary.name} fehlen die Positionen der Grüns. Im Platz-'
        'Editor ergänzen, dann nochmals versuchen.',
        error: true,
      );
      return;
    }
    final layout = layouts.length == 1
        ? layouts.single
        : await showDialog<CourseLayout>(
            context: context,
            builder: (context) => SimpleDialog(
              title: const Text('Welcher Platz?'),
              children: [
                for (final layout in layouts)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, layout),
                    child: Text(layout.name),
                  ),
              ],
            ),
          );
    final link = _link;
    if (layout == null || link == null || !mounted) {
      _say(null);
      return;
    }
    final json = trackerCourseJson(
      id: '${CourseRepository.keyFor(summary.osmIds)}|${layout.name}',
      course: details,
      layout: layout,
      clubs: source.clubs,
    );
    setState(() {
      _phase = _Phase.updating;
      _progress = 0;
      _transferLabel = 'Platz';
    });
    _say(null);
    try {
      await sendCourse(
        link,
        json,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() => _phase = _Phase.connected);
      final missing = layout.holes.where((h) => !h.hasLine).length;
      _say(
        '${layout.name} ist auf dem Tracker '
        '(${(json.length / 1024).toStringAsFixed(1)} KB).'
        '${missing > 0 ? ' Bei $missing Löchern fehlt das Grün.' : ''}'
        ' Starten auf dem Tracker in der Platzliste.',
      );
    } catch (e) {
      if (!mounted) return;
      if (_link != null) setState(() => _phase = _Phase.connected);
      _say('Platz nicht übertragen: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                const CircleBackButton(),
                const SizedBox(width: 12),
                Text(
                  'Tracker',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_message case final message?) ...[
              _Notice(text: message, error: _messageIsError),
              const SizedBox(height: 14),
            ],
            ...switch (_phase) {
              _Phase.idle || _Phase.searching => _searchSection(),
              _Phase.connecting => [
                _Waiting(text: 'Verbinde mit ${_tracker?.name ?? 'Tracker'} …'),
              ],
              _Phase.connected || _Phase.updating => _connectedSection(),
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _searchSection() {
    final searching = _phase == _Phase.searching;
    final trackers = _found.values.toList()
      ..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));
    return [
      const Text(
        'Tracker einschalten und in die Nähe halten.',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
      const SizedBox(height: 14),
      FilledButton(
        onPressed: searching ? _stopSearch : _search,
        child: Text(searching ? 'Suche stoppen' : 'Tracker suchen'),
      ),
      if (searching && trackers.isEmpty) ...[
        const SizedBox(height: 22),
        const _Waiting(text: 'Suche …'),
      ],
      if (trackers.isNotEmpty) ...[
        const SizedBox(height: 22),
        const Text('GEFUNDEN', style: AppTheme.overline),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (final tracker in trackers)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.bluetooth_rounded,
                      color: AppColors.green,
                    ),
                    title: Text(
                      tracker.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: tracker.rssi == null
                        ? null
                        : Text('Signal ${tracker.rssi} dBm'),
                    trailing: const Text(
                      'Verbinden',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.green,
                      ),
                    ),
                    onTap: () => _connect(tracker),
                  ),
              ],
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _connectedSection() {
    final status = _status;
    final firmware = _firmware;
    final trackerVersion = _trackerVersion ?? '?';
    final outdated =
        firmware != null &&
        compareVersions(trackerVersion, firmware.version) < 0;
    final updating = _phase == _Phase.updating;

    String yesNo(bool value) => value ? 'ja' : 'nein';
    return [
      const Text('STATUS', style: AppTheme.overline),
      const SizedBox(height: 10),
      AppCard(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
        child: Column(
          children: [
            _Row('Gerät', _tracker?.name ?? 'Tracker'),
            if (status == null)
              const _Row('GPS', 'warte auf Meldung …')
            else ...[
              _Row('GPS antwortet', yesNo(status.gpsResponding)),
              _Row(
                'Position',
                status.fix
                    ? '${status.latitude!.toStringAsFixed(5)}, '
                          '${status.longitude!.toStringAsFixed(5)}'
                    : 'noch kein Fix',
              ),
              _Row(
                'Satelliten',
                '${status.satellites} genutzt, ${status.inView} in Sicht',
              ),
              _Row(
                'Akku',
                [
                  if (status.batteryPercent case final p?) '$p %',
                  if (status.batteryMillivolts case final mv?)
                    '${(mv / 1000).toStringAsFixed(2)} V',
                  if (status.usbPower) 'USB',
                ].join(' · ').ifEmpty('unbekannt'),
              ),
            ],
          ],
        ),
      ),
      if (widget.courses != null) ...[
        const SizedBox(height: 22),
        const Text('PLATZ', style: AppTheme.overline),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Row('Auf dem Tracker', status?.courseName ?? 'keiner'),
              if (status?.hole case final hole?) _Row('Loch', '$hole'),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: updating ? null : _sendCourse,
                child: const Text('Platz übertragen'),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 22),
      const Text('FIRMWARE', style: AppTheme.overline),
      const SizedBox(height: 10),
      AppCard(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Row('Auf dem Tracker', trackerVersion),
            _Row('In der App', firmware?.version ?? 'keine'),
            const SizedBox(height: 10),
            if (updating && _transferLabel == 'Update') ...[
              LinearProgressIndicator(
                value: _progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: AppColors.green,
                backgroundColor: AppColors.surfaceMuted,
              ),
              const SizedBox(height: 8),
              Text(
                '$_transferLabel ${(_progress * 100).floor()} % – Tracker nahe '
                'beim Handy lassen',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ] else if (firmware != null && !updating)
              outdated
                  ? FilledButton(
                      onPressed: _update,
                      child: Text('Auf ${firmware.version} aktualisieren'),
                    )
                  : OutlinedButton(
                      onPressed: _update,
                      child: const Text('Firmware neu aufspielen'),
                    ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      if (!updating)
        TextButton(onPressed: _disconnect, child: const Text('Trennen')),
    ];
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        const SizedBox(width: 12),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.error});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: error ? AppColors.dangerTint : AppColors.greenTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: error ? AppColors.danger : AppColors.greenDark,
        ),
      ),
    );
  }
}

/// Platz wählen: Suchfeld und Liste aller Plätze.
class _CoursePickerScreen extends StatefulWidget {
  const _CoursePickerScreen({required this.courses});

  final List<CourseSummary> courses;

  @override
  State<_CoursePickerScreen> createState() => _CoursePickerScreenState();
}

class _CoursePickerScreenState extends State<_CoursePickerScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final matches =
        widget.courses
            .where(
              (c) =>
                  query.isEmpty ||
                  c.name.toLowerCase().contains(query) ||
                  c.place.toLowerCase().contains(query),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  const CircleBackButton(),
                  const SizedBox(width: 12),
                  Text(
                    'Platz wählen',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                autofocus: true,
                onChanged: (text) => setState(() => _query = text),
                decoration: InputDecoration(
                  hintText: 'Platz oder Ort suchen',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: matches.length,
                itemBuilder: (context, i) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    matches[i].name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(matches[i].place),
                  onTap: () => Navigator.pop(context, matches[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
