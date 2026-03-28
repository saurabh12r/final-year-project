import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import 'app_state_service.dart';
import 'sos_chat_service.dart';

/// SOS writes follow `sos_firestore_schema.md` — client does not implement matching/FCM.
class SosService extends GetxService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _helperAssignmentSub;

  /// When `primaryHelperId` on an active SOS matches [uid], updates helper state and routes from dashboard.
  /// Kept on this service so it survives leaving the dashboard route.
  void watchHelperAssignment(String? uid) {
    _helperAssignmentSub?.cancel();
    _helperAssignmentSub = null;
    if (uid == null) return;
    _helperAssignmentSub = _db
        .collection('sos_requests')
        .where('primaryHelperId', isEqualTo: uid)
        .where('status', isEqualTo: 'ACTIVE')
        .limit(1)
        .snapshots()
        .listen(
      (snap) {
        if (!Get.isRegistered<AppStateService>()) return;
        final app = Get.find<AppStateService>();
        if (snap.docs.isEmpty) {
          if (app.activeSos.value?.role == SosRole.helper) {
            app.activeSos.value = null;
            if (Get.currentRoute == AppRoutes.sosHelper) {
              Get.offAllNamed(AppRoutes.dashboard);
            }
          }
          return;
        }
        final sosId = snap.docs.first.id;
        app.activeSos.value = ActiveSos(id: sosId, role: SosRole.helper);
        if (Get.currentRoute == AppRoutes.dashboard) {
          Get.offAllNamed(AppRoutes.sosHelper);
        }
      },
      onError: (Object e, StackTrace st) {
        debugPrint('watchHelperAssignment error: $e\n$st');
      },
    );
  }

  void stopHelperAssignmentWatch() {
    _helperAssignmentSub?.cancel();
    _helperAssignmentSub = null;
  }

  /// Creates `sos_requests/{sosId}` with schema fields only.
  Future<String?> createSosRequest({
    required String senderId,
    required double lat,
    required double lng,
  }) async {
    try {
      final ref = await _db.collection('sos_requests').add(<String, dynamic>{
        'senderId': senderId,
        'status': 'SEARCHING',
        'lat': lat,
        'lng': lng,
        'candidateQueue': <dynamic>[],
        'currentBatchIndex': 0,
        'batchSize': 3,
        'primaryHelperId': null,
        'createdAt': FieldValue.serverTimestamp(),
        'resolvedAt': null,
      });
      await SosChatService.instance.createChatForSos(sosId: ref.id, senderId: senderId);
      return ref.id;
    } catch (e, st) {
      debugPrint('createSosRequest failed: $e\n$st');
      return null;
    }
  }

  /// `users/{uid}.activeSOSId` — merge.
  Future<void> setUserActiveSosId(String uid, String sosId) async {
    await _db.collection('users').doc(uid).set(
          <String, dynamic>{'activeSOSId': sosId},
          SetOptions(merge: true),
        );
  }

  /// Clears active SOS on the user document (merge).
  Future<void> clearUserActiveSos(String uid) async {
    await _db.collection('users').doc(uid).set(
          <String, dynamic>{'activeSOSId': null},
          SetOptions(merge: true),
        );
  }

  /// Sender marks emergency resolved — updates `sos_requests` + user per schema.
  Future<void> completeSosForSender({
    required String uid,
    required String sosId,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('sos_requests').doc(sosId), <String, dynamic>{
      'status': 'COMPLETED',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      _db.collection('users').doc(uid),
      <String, dynamic>{'activeSOSId': null},
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  @override
  void onClose() {
    _helperAssignmentSub?.cancel();
    super.onClose();
  }
}
