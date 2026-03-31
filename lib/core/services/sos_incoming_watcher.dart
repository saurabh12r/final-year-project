import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import 'app_state_service.dart';
import 'sos_incoming_payload.dart';
import 'sos_local_notifications.dart';

/// Listens in **real-time** to `sos_requests` while the app is in the
/// foreground.  When a `SEARCHING` SOS arrives that:
///   • was NOT sent by this user,
///   • has this user's UID in `candidateQueue` (i.e. "sent to me"), OR the
///     `candidateQueue` field is absent (legacy / Cloud Function hasn't written it yet),
///   • has NOT been responded to yet, and
///   • is not past its `expiresAt` timestamp (if set),
/// it immediately navigates to [AppRoutes.alertIncoming].
class SosIncomingWatcher extends GetxService {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// IDs already shown this session — prevents duplicate navigation
  /// when the stream emits the same doc multiple times.
  final _shownIds = <String>{};

  /// IDs the user has responded to (cached locally to avoid repeated reads).
  final _respondedIds = <String>{};

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Call this once after the user logs in.
  void startWatching() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _sub?.cancel();
    _shownIds.clear();
    _respondedIds.clear();
    _attachStream(uid);
    debugPrint('[SosIncomingWatcher] started for $uid');
  }

  /// Call on logout to stop the stream.
  void stopWatching() {
    _sub?.cancel();
    _sub = null;
    _shownIds.clear();
    _respondedIds.clear();
    debugPrint('[SosIncomingWatcher] stopped');
  }

  @override
  void onClose() {
    stopWatching();
    super.onClose();
  }

  // ── Internal ──────────────────────────────────────────────────────────────

  void _attachStream(String uid) {
    // Listen to all SEARCHING SOS — we'll filter candidateQueue client-side
    // because Firestore `array-contains` on candidateQueue is used by Cloud
    // Functions and may not always be set before this snapshot fires.
    _sub = _db
        .collection('sos_requests')
        .where('status', isEqualTo: 'SEARCHING')
        .snapshots()
        .listen(
      (snap) => _onSnapshot(snap, uid),
      onError: (Object e, StackTrace st) =>
          debugPrint('[SosIncomingWatcher] stream error: $e\n$st'),
    );
  }

  Future<void> _onSnapshot(
    QuerySnapshot<Map<String, dynamic>> snap,
    String uid,
  ) async {
    // Skip if user is already in an active SOS (sender or helper).
    if (Get.isRegistered<AppStateService>()) {
      if (Get.find<AppStateService>().activeSos.value != null) return;
    }

    // Do not interrupt helper or incoming screens.
    final route = Get.currentRoute;
    if (route == AppRoutes.sosHelper || route == AppRoutes.alertIncoming) return;

    for (final doc in snap.docs) {
      final data = doc.data();
      final sosId = doc.id;

      // ── Filter 1: Skip own SOS ─────────────────────────────────────────
      if (data['senderId']?.toString() == uid) continue;

      // ── Filter 2: Must be in candidateQueue (if populated) ────────────
      // If the field doesn't exist yet (Cloud Function hasn't written it),
      // we still show the alert so we don't miss genuine dispatches.
      final rawQueue = data['candidateQueue'];
      if (rawQueue is List && rawQueue.isNotEmpty) {
        final inQueue = rawQueue.any((e) => e?.toString() == uid);
        if (!inQueue) {
          debugPrint('[SosIncomingWatcher] $sosId: not in candidateQueue, skipping');
          continue;
        }
      }

      // ── Filter 3: Not expired (optional expiresAt field) ──────────────
      final expiresRaw = data['expiresAt'];
      if (expiresRaw is Timestamp) {
        if (expiresRaw.toDate().isBefore(DateTime.now())) {
          debugPrint('[SosIncomingWatcher] $sosId: expired, skipping');
          continue;
        }
      }

      // ── Filter 4: Skip if already shown this session ───────────────────
      if (_shownIds.contains(sosId)) continue;

      // ── Filter 5: Skip if we know the user already responded ───────────
      if (_respondedIds.contains(sosId)) continue;

      // ── Filter 6: Verify the user hasn't responded (one-shot read) ─────
      final alreadyResponded = await _hasResponded(sosId, uid);
      if (alreadyResponded) {
        _respondedIds.add(sosId);
        continue;
      }

      // Mark as shown before navigating to prevent re-entry on next emission.
      _shownIds.add(sosId);

      final payload = SosIncomingPayload(
        sosId: sosId,
        senderId: data['senderId']?.toString(),
        lat: (data['lat'] as num?)?.toDouble(),
        lng: (data['lng'] as num?)?.toDouble(),
        senderName: data['senderName']?.toString() ??
            data['sender_name']?.toString(),
      );

      // Show local notification (sound/vibration even in foreground).
      await SosLocalNotifications.showSosAlert(payload);

      // Navigate on the next frame to avoid mid-build navigation.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Re-check route — another callback might have navigated already.
        final current = Get.currentRoute;
        if (current == AppRoutes.sosHelper) return;
        if (current == AppRoutes.alertIncoming) {
          final args = Get.arguments;
          if (args is Map && args['sosId']?.toString() == sosId) return;
        }
        debugPrint('[SosIncomingWatcher] navigating to alertIncoming: $sosId');
        Get.toNamed(
          AppRoutes.alertIncoming,
          arguments: payload.toRouteArguments(),
        );
      });

      // Handle only one SOS per snapshot emission.
      return;
    }
  }

  Future<bool> _hasResponded(String sosId, String uid) async {
    try {
      final snap = await _db
          .collection('sos_responses')
          .where('sosId', isEqualTo: sosId)
          .where('userId', isEqualTo: uid)
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (e) {
      debugPrint('[SosIncomingWatcher] response check error: $e');
      return false;
    }
  }
}
