import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geolocator/geolocator.dart';

import '../../firebase_options.dart';
import 'auth_uid_cache.dart';
import 'sos_service.dart';

/// Outcome of creating an SOS from the BLE hardware path (foreground-task isolate).
/// Mirrors [DashboardController.startSosSender] Firestore steps without Get/UI.
class SosHardwareTriggerResult {
  const SosHardwareTriggerResult._({
    required this.ok,
    this.sosId,
    this.message,
  });

  final bool ok;
  final String? sosId;
  final String? message;

  static SosHardwareTriggerResult success(String sosId) =>
      SosHardwareTriggerResult._(ok: true, sosId: sosId);

  static SosHardwareTriggerResult failure(String message) =>
      SosHardwareTriggerResult._(ok: false, message: message);
}

/// Shared SOS creation used by the BLE notify → `"1"` path inside the foreground service.
final class SosHardwareTrigger {
  SosHardwareTrigger._();

  static Future<void> _ensureFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
  }

  static Future<String?> _resolveUid() async {
    await _ensureFirebase();
    final cached = await AuthUidCache.getUid();
    if (cached != null && cached.isNotEmpty) return cached;
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (e, st) {
      debugPrint('[BLE][SOS] auth read failed: $e\n$st');
      return null;
    }
  }

  /// Same high-accuracy one-shot as [LocationService.getCurrentPosition] (no time limit).
  static Future<Position?> _getFix() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e, st) {
      debugPrint('[BLE][SOS] getCurrentPosition failed: $e\n$st');
      return null;
    }
  }

  static Future<SosHardwareTriggerResult> triggerFromBleHardware() async {
    await _ensureFirebase();

    final uid = await _resolveUid();
    if (uid == null || uid.isEmpty) {
      debugPrint('[BLE][SOS] triggerFromBleHardware: not signed in');
      return SosHardwareTriggerResult.failure('not_signed_in');
    }

    final db = FirebaseFirestore.instance;
    try {
      final fresh = await db.collection('users').doc(uid).get();
      final aid = fresh.data()?['activeSOSId'];
      if (aid is String && aid.isNotEmpty) {
        debugPrint('[BLE][SOS] triggerFromBleHardware: active SOS already on user doc');
        return SosHardwareTriggerResult.failure('already_active');
      }
    } catch (e, st) {
      debugPrint('[BLE][SOS] user read failed: $e\n$st');
      return SosHardwareTriggerResult.failure('user_read_failed');
    }

    final pos = await _getFix();
    if (pos == null) {
      debugPrint('[BLE][SOS] triggerFromBleHardware: no location fix');
      return SosHardwareTriggerResult.failure('location_failed');
    }

    debugPrint(
      '[BLE][SOS] triggerFromBleHardware: creating SOS (lat=${pos.latitude}, lng=${pos.longitude})',
    );

    final sosService = SosService();
    final sosId = await sosService.createSosRequest(
      senderId: uid,
      lat: pos.latitude,
      lng: pos.longitude,
    );
    if (sosId == null) {
      debugPrint('[BLE][SOS] createSosRequest returned null');
      return SosHardwareTriggerResult.failure('create_failed');
    }

    try {
      await sosService.setUserActiveSosId(uid, sosId);
    } catch (e, st) {
      debugPrint('[BLE][SOS] setUserActiveSosId failed: $e\n$st');
      return SosHardwareTriggerResult.failure('set_active_failed');
    }

    debugPrint('[BLE][SOS] triggerFromBleHardware: success sosId=$sosId');
    return SosHardwareTriggerResult.success(sosId);
  }
}
