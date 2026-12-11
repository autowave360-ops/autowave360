import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:geolocator/geolocator.dart';

import '../../../data/backend.dart';
import '../../../data/models/models.dart';

/// Shares the mechanic's live position with the driver, but ONLY while a job is
/// "en route". Starts on "Start trip", stops on arrival, cancellation or finish.
class LocationPublisher {
  LocationPublisher._();
  static final LocationPublisher instance = LocationPublisher._();

  StreamSubscription<Position>? _sub;
  DateTime _lastSent = DateTime.fromMillisecondsSinceEpoch(0);
  bool get isRunning => _sub != null;

  Future<bool> ensurePermission() async {
    if (backend.isDemo) return true;
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    return p != LocationPermission.denied && p != LocationPermission.deniedForever;
  }

  Future<void> sync(List<ServiceRequest> jobs) async {
    if (backend.isDemo) return;
    final needs = jobs.any((j) => j.status == RequestStatus.enRoute);
    if (needs && !isRunning) {
      await start();
    } else if (!needs && isRunning) {
      await stop();
    }
  }

  Future<void> start() async {
    if (isRunning || !await ensurePermission()) return;
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        intervalDuration: const Duration(seconds: 5),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'AutoWave',
          notificationText: 'Sharing your location with the driver',
          enableWakeLock: true,
        ),
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      settings = AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: 10,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    } else {
      settings = const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10);
    }
    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(_onPosition, onError: (_) {});
    try {
      await _send(await Geolocator.getCurrentPosition(locationSettings: settings));
    } catch (_) {}
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  Future<void> _onPosition(Position p) async {
    if (DateTime.now().difference(_lastSent) < const Duration(seconds: 4)) return;
    await _send(p);
  }

  Future<void> _send(Position p) async {
    _lastSent = DateTime.now();
    try {
      await backend.publishLocation(p.latitude, p.longitude, p.heading >= 0 ? p.heading : null);
    } catch (_) {}
  }
}
