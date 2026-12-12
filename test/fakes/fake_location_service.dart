import 'dart:async';

import 'package:parlo/models/geo_point.dart';
import 'package:parlo/services/location_service.dart';

/// Standort für Tests: feste Werte statt GPS.
class FakeLocationService implements LocationService {
  FakeLocationService({
    this.access = LocationAccess.denied,
    this.answerOnRequest = LocationAccess.granted,
    this.position,
  });

  /// Aktueller Stand der Erlaubnis.
  LocationAccess access;

  /// Was der "Dialog" bei [requestAccess] antwortet.
  LocationAccess answerOnRequest;
  GeoPoint? position;

  int requests = 0;
  int settingsOpened = 0;

  /// Positionen für [positions], von Tests mit `add` gefüttert.
  ///
  /// `sync: true`: `add` liefert sofort an die Zuhörer. Ein normaler
  /// Controller würde erst in einer echten "Microtask" liefern, die die
  /// simulierte Uhr von `testWidgets` nicht abarbeitet, wenn der
  /// Controller ausserhalb des Tests (in setUp) entstanden ist.
  final controller = StreamController<GeoPoint>.broadcast(sync: true);

  @override
  Future<LocationAccess> checkAccess() async => access;

  @override
  Future<LocationAccess> requestAccess() async {
    requests++;
    return access = answerOnRequest;
  }

  @override
  Future<GeoPoint?> currentPosition() async =>
      access == LocationAccess.granted ? position : null;

  @override
  Stream<GeoPoint> positions() => controller.stream;

  @override
  Future<void> openSettings() async => settingsOpened++;
}
