import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import 'app_state_service.dart';
import 'sos_incoming_payload.dart';
import 'sos_local_notifications.dart';

/// Checks Firestore for any active SEARCHING SOS the current user hasn't
/// responded to yet, and opens the alert-incoming screen (+ notification).
///
/// Guards applied (same logic as [SosIncomingWatcher]):
///   • Not the current user's own SOS.
///   • User is in `candidateQueue` (if the field exists and is non-empty).
///   • SOS has not passed its `expiresAt` (if set).
///   • User has not already responded.
///
/// Call on app start and every time the app resumes from background.
abstract final class SosAlertCheck {
  static bool _running = false;

  static Future<void> run() async {
    if (_running) return;
    _running = true;
    try {
      await _run();
    } finally {
      _running = false;
    }
  }

  static Future<void> _run() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    // Skip if already in an active SOS (sender or helper).
    if (Get.isRegistered<AppStateService>()) {
      final active = Get.find<AppStateService>().activeSos.value;
      if (active != null) return;
    }

    // Guard — do not interrupt the helper or incoming screens.
    final currentRoute = Get.currentRoute;
    if (currentRoute == AppRoutes.sosHelper) return;

    final db = FirebaseFirestore.instance;

    // 1 — recent SEARCHING SOS requests.
    final sosSnap = await db
        .collection('sos_requests')
        .where('status', isEqualTo: 'SEARCHING')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .get();

    // Filter out the user's own SOS.
    final candidates = sosSnap.docs
        .where((d) => d.data()['senderId']?.toString() != uid)
        .toList();

    if (candidates.isEmpty) return;

    // 2 — check which ones the user already responded to (single batched read).
    final candidateIds = candidates.map((d) => d.id).toList();
    final responseSnap = await db
        .collection('sos_responses')
        .where('sosId', whereIn: candidateIds)
        .where('userId', isEqualTo: uid)
        .get();

    final respondedIds = responseSnap.docs
        .map((d) => d.data()['sosId']?.toString() ?? '')
        .toSet();

    // 3 — pick the most recent unresponded SOS that was dispatched to this user.
    for (final doc in candidates) {
      if (respondedIds.contains(doc.id)) continue;

      final data = doc.data();

      // ── candidateQueue filter: only show SOS dispatched to this user ──
      final rawQueue = data['candidateQueue'];
      if (rawQueue is List && rawQueue.isNotEmpty) {
        final inQueue = rawQueue.any((e) => e?.toString() == uid);
        if (!inQueue) continue;
      }

      // ── expiresAt filter: skip if the SOS has expired ─────────────────
      final expiresRaw = data['expiresAt'];
      if (expiresRaw is Timestamp) {
        if (expiresRaw.toDate().isBefore(DateTime.now())) continue;
      }

      final sosId = doc.id;
      final senderId = data['senderId']?.toString();
      final lat = (data['lat'] as num?)?.toDouble();
      final lng = (data['lng'] as num?)?.toDouble();
      final senderName = data['senderName']?.toString() ??
          data['sender_name']?.toString();

      final payload = SosIncomingPayload(
        sosId: sosId,
        senderId: senderId,
        lat: lat,
        lng: lng,
        senderName: senderName,
      );

      // Show a local notification so the user hears the alert.
      await SosLocalNotifications.showSosAlert(payload);

      // Navigate to the alert-incoming screen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final route = Get.currentRoute;
        if (route == AppRoutes.sosHelper) return;
        if (route == AppRoutes.alertIncoming) {
          final args = Get.arguments;
          if (args is Map && args['sosId']?.toString() == sosId) return;
        }
        Get.toNamed(
          AppRoutes.alertIncoming,
          arguments: payload.toRouteArguments(),
        );
      });

      return; // Handle only the most recent unresponded SOS per check.
    }
  }
}
