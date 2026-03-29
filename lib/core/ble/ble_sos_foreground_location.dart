import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geolocator/geolocator.dart';

import '../../features/auth/user_firestore_setup.dart';
import '../../firebase_options.dart';
import '../services/auth_uid_cache.dart';

/// Writes live location to `users/{uid}` from the foreground-task isolate.
///
/// Uses the same stream + throttle logic as the main-isolate [LocationService]:
/// distance filter 10 m, min 8 s between writes, min 12 m movement.
final class BleSosForegroundLocation {
  BleSosForegroundLocation._();

  static final BleSosForegroundLocation instance = BleSosForegroundLocation._();

  StreamSubscription<Position>? _positionSub;
  DateTime? _lastWriteAt;
  Position? _lastSyncedPosition;

  static const Duration _minWriteInterval = Duration(seconds: 30);
  static const double _minDistanceMeters = 15.0;

  Future<void> start() async {
    await stop();
    await _ensureFirebase();

    if (!await _ensureLocationPermission()) {
      debugPrint('[Location][FG] permission not granted');
      return;
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen(
      (pos) async => _pushIfNeeded(pos),
      onError: (Object e, StackTrace st) {
        debugPrint('[Location][FG] stream error: $e\n$st');
      },
    );
    debugPrint('[Location][FG] stream started');
  }

  Future<void> stop() async {
    await _positionSub?.cancel();
    _positionSub = null;
    _lastWriteAt = null;
    _lastSyncedPosition = null;
  }

  Future<void> _ensureFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
  }

  Future<String?> _resolveUid() async {
    final cached = await AuthUidCache.getUid();
    if (cached != null && cached.isNotEmpty) return cached;
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (e) {
      return null;
    }
  }

  Future<void> _pushIfNeeded(Position pos) async {
    final now = DateTime.now();
    final tooSoon =
        _lastWriteAt != null && now.difference(_lastWriteAt!) < _minWriteInterval;
    if (tooSoon && !_hasMovedEnough(pos)) return;

    final uid = await _resolveUid();
    if (uid == null) return;

    try {
      await UserFirestoreSetup.updateUserLocation(
        uid: uid,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      _lastWriteAt = now;
      _lastSyncedPosition = pos;
      debugPrint(
        '[Location][FG] updated (lat=${pos.latitude}, lng=${pos.longitude})',
      );
    } catch (e, st) {
      debugPrint('[Location][FG] write failed: $e\n$st');
    }
  }

  bool _hasMovedEnough(Position current) {
    final prev = _lastSyncedPosition;
    if (prev == null) return true;
    return Geolocator.distanceBetween(
          prev.latitude,
          prev.longitude,
          current.latitude,
          current.longitude,
        ) >=
        _minDistanceMeters;
  }

  Future<bool> _ensureLocationPermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var geo = await Geolocator.checkPermission();
      if (geo == LocationPermission.denied) {
        geo = await Geolocator.requestPermission();
      }
      return geo != LocationPermission.denied &&
          geo != LocationPermission.deniedForever;
    } catch (e) {
      return false;
    }
  }
}
