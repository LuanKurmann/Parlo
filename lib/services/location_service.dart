import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/geo_point.dart';

/// Darf die App den Standort verwenden?
enum LocationAccess {
  /// Freigegeben.
  granted,

  /// Noch nicht gefragt oder einmal abgelehnt: Man darf nochmals fragen.
  denied,

  /// Dauerhaft abgelehnt: Ändern geht nur noch in den Einstellungen.
  deniedForever,

  /// Die Ortungsdienste des Handys sind ganz ausgeschaltet.
  serviceOff,
}

/// Zugriff auf den Standort.
///
/// `abstract`: Diese Klasse beschreibt nur, *was* es gibt. Die App
/// benutzt [GeolocatorLocationService] (echtes GPS), Tests einen Ersatz
/// mit festen Koordinaten. So lässt sich alles ohne GPS testen.
abstract class LocationService {
  /// Aktueller Stand, ohne zu fragen (kein Dialog).
  Future<LocationAccess> checkAccess();

  /// Fragt nach der Erlaubnis (zeigt den System-Dialog, falls möglich).
  Future<LocationAccess> requestAccess();

  /// Aktuelle Position, oder null, wenn es nicht klappt.
  Future<GeoPoint?> currentPosition();

  /// Laufende Positionen, z. B. während einer Runde.
  Stream<GeoPoint> positions();

  /// Öffnet die Einstellungen der App (nach "dauerhaft abgelehnt").
  Future<void> openSettings();
}

/// Echtes GPS über das Paket `geolocator`.
class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationAccess> checkAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    return _map(await Geolocator.checkPermission());
  }

  @override
  Future<LocationAccess> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    return _map(await Geolocator.requestPermission());
  }

  LocationAccess _map(LocationPermission p) => switch (p) {
    LocationPermission.always ||
    LocationPermission.whileInUse => LocationAccess.granted,
    LocationPermission.deniedForever => LocationAccess.deniedForever,
    LocationPermission.denied ||
    LocationPermission.unableToDetermine => LocationAccess.denied,
  };

  @override
  Future<GeoPoint?> currentPosition() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          // Nicht ewig warten, z. B. in einem Gebäude ohne Empfang.
          timeLimit: Duration(seconds: 15),
        ),
      );
      return GeoPoint(p.latitude, p.longitude);
    } on Exception {
      return null;
    }
  }

  @override
  Stream<GeoPoint> positions() => Geolocator.getPositionStream(
    locationSettings: switch (defaultTargetPlatform) {
      // Android fragt sonst nur etwa alle 5 Sekunden ab. Wer beim Ball
      // ankommt und sofort "Ball hier" tippt, soll die neue Position haben.
      TargetPlatform.android => AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 2,
        intervalDuration: const Duration(seconds: 1),
      ),
      // iOS: zu Fuss unterwegs; nicht automatisch pausieren, wenn man
      // eine Weile still steht (z. B. auf dem Abschlag wartet).
      TargetPlatform.iOS => AppleSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 2,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
      ),
      _ => const LocationSettings(
        accuracy: LocationAccuracy.best,
        // Erst nach 2 m Bewegung eine neue Position melden: spart Akku.
        distanceFilter: 2,
      ),
    },
  ).map((p) => GeoPoint(p.latitude, p.longitude));

  @override
  Future<void> openSettings() => Geolocator.openAppSettings();
}
