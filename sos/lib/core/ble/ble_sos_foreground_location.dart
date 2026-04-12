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
/// Uses [Geolocator.getCurrentPosition] (one-shot, no Activity required) driven
/// by the task handler's `onRepeatEvent` tick.  The stream API is intentionally
/// avoided because it requires Android Activity context that is unavailable
/// inside a foreground-service isolate.
final class BleSosForegroundLocation {
  BleSosForegroundLocation._();

  static final BleSosForegroundLocation instance =
      BleSosForegroundLocation._();

  bool _active = false;
  Position? _lastSyncedPosition;
  DateTime? _lastWriteAt;

  static const Duration _minWriteInterval = Duration(seconds: 30);
  static const double _minDistanceMeters = 15.0;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  Future<void> start() async {
    _active = true;
    await _ensureFirebase();

    if (!await _ensureLocationPermission()) {
      debugPrint('[Location][FG] permission not granted — skipping');
      return;
    }

    // Do an immediate first fix so there is no 30-second gap at startup.
    await updateNow();
    debugPrint('[Location][FG] started (timer-driven mode)');
  }

  Future<void> stop() async {
    _active = false;
    _lastWriteAt = null;
    _lastSyncedPosition = null;
    debugPrint('[Location][FG] stopped');
  }

  /// Called by [_SafetyForegroundTaskHandler.onRepeatEvent] every 30 s.
  Future<void> updateNow() async {
    if (!_active) return;

    Position pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e, st) {
      debugPrint('[Location][FG] getCurrentPosition failed: $e\n$st');
      return;
    }

    await _pushIfNeeded(pos);
  }

  // ── Write to Firestore ─────────────────────────────────────────────────────

  Future<void> _pushIfNeeded(Position pos) async {
    final now = DateTime.now();
    final tooSoon = _lastWriteAt != null &&
        now.difference(_lastWriteAt!) < _minWriteInterval;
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
      debugPrint('[Location][FG] Firestore write failed: $e\n$st');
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

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<void> _ensureFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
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
      debugPrint('[Location][FG] permission check failed: $e');
      return false;
    }
  }
}
