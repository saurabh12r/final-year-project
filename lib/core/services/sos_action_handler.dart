import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import 'app_state_service.dart';
import 'sos_chat_service.dart';
import 'sos_incoming_payload.dart';
import 'sos_service.dart';

/// Unified ACCEPT / DECLINE handling (same Firestore rules as in-app buttons).
///
/// Call from UI, FCM foreground, local-notification callbacks, and background isolates.
/// Does not navigate or show snackbars — use [SosActionResult] in the caller.
class SosActionHandler {
  SosActionHandler._();

  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static bool _busy = false;

  static String _normStatus(dynamic v) => v?.toString().trim().toUpperCase() ?? '';

  /// [action]: `ACCEPT` or `DECLINE` (case-insensitive).
  static Future<SosActionResult> execute({
    required String action,
    required SosIncomingPayload payload,
  }) async {
    final op = action.trim().toUpperCase();
    if (op != 'ACCEPT' && op != 'DECLINE') {
      return SosActionResult.failure('Invalid action');
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return SosActionResult.failure('Not signed in');
    }

    final sosId = payload.sosId;
    if (sosId.isEmpty) {
      return SosActionResult.failure('Missing SOS id');
    }

    if (_busy) {
      return SosActionResult.failure('Please wait');
    }

    if (op == 'DECLINE') {
      return _decline(uid: uid, sosId: sosId);
    }
    return _accept(uid: uid, sosId: sosId);
  }

  static Future<SosActionResult> _decline({
    required String uid,
    required String sosId,
  }) async {
    _busy = true;
    try {
      if (await _alreadyHasResponse(uid: uid, sosId: sosId)) {
        return SosActionResult.failure('You already responded to this request.');
      }

      await _db.collection('sos_responses').add(<String, dynamic>{
        'sosId': sosId,
        'userId': uid,
        'response': 'DECLINED',
        'createdAt': FieldValue.serverTimestamp(),
        'respondedAt': FieldValue.serverTimestamp(),
      });
      return const SosActionResult.success(
        SosPostAction.popIncoming,
      );
    } catch (e, st) {
      debugPrint('handleSOSAction DECLINE: $e\n$st');
      return SosActionResult.failure('Could not send response. Check connection and try again.');
    } finally {
      _busy = false;
    }
  }

  static Future<bool> _alreadyHasResponse({
    required String uid,
    required String sosId,
  }) async {
    try {
      final q = await _db
          .collection('sos_responses')
          .where('sosId', isEqualTo: sosId)
          .limit(50)
          .get();
      for (final doc in q.docs) {
        final u = doc.data()['userId']?.toString();
        if (u == uid) return true;
      }
      return false;
    } catch (e, st) {
      debugPrint('_alreadyHasResponse: $e\n$st');
      return false;
    }
  }

  static Future<SosActionResult> _accept({
    required String uid,
    required String sosId,
  }) async {
    ActiveSos? active;
    if (Get.isRegistered<AppStateService>()) {
      active = Get.find<AppStateService>().activeSos.value;
    }
    if (active != null && active.id != sosId) {
      return SosActionResult.failure('Finish your current SOS first.');
    }

    _busy = true;
    try {
      final sosRef = _db.collection('sos_requests').doc(sosId);
      final responseRef = _db.collection('sos_responses').doc();

      await _db.runTransaction((txn) async {
        final sosSnap = await txn.get(sosRef);
        if (!sosSnap.exists) throw Exception('SOS no longer exists.');

        final st = _normStatus(sosSnap.data()?['status']);
        if (st != 'SEARCHING') {
          throw Exception(
            st == 'ACTIVE'
                ? 'This SOS was already accepted.'
                : 'This SOS is no longer available to accept.',
          );
        }

        txn.update(sosRef, <String, dynamic>{
          'status': 'ACTIVE',
          'primaryHelperId': uid,
        });
        txn.set(responseRef, <String, dynamic>{
          'sosId': sosId,
          'userId': uid,
          'response': 'ACCEPTED',
          'createdAt': FieldValue.serverTimestamp(),
          'respondedAt': FieldValue.serverTimestamp(),
        });
      });

      await SosChatService.instance.addParticipant(sosId: sosId, userId: uid);

      if (Get.isRegistered<AppStateService>()) {
        Get.find<AppStateService>().activeSos.value =
            ActiveSos(id: sosId, role: SosRole.helper);
      }
      if (Get.isRegistered<SosService>()) {
        Get.find<SosService>().watchHelperAssignment(uid);
      }

      return const SosActionResult.success(SosPostAction.navigateHelper);
    } catch (e, st) {
      debugPrint('handleSOSAction ACCEPT: $e\n$st');
      final msg = e is Exception
          ? e.toString().replaceFirst('Exception: ', '')
          : 'Could not accept. Try again.';
      return SosActionResult.failure(msg);
    } finally {
      _busy = false;
    }
  }
}

enum SosPostAction { none, navigateHelper, popIncoming }

class SosActionResult {
  const SosActionResult._({
    required this.success,
    this.errorMessage,
    this.postAction = SosPostAction.none,
  });

  const SosActionResult.success(SosPostAction action)
      : this._(success: true, postAction: action);

  const SosActionResult.failure(String message)
      : this._(success: false, errorMessage: message);

  final bool success;
  final String? errorMessage;
  final SosPostAction postAction;
}

/// Single entry for ACCEPT / DECLINE — UI buttons and notification actions.
Future<SosActionResult> handleSOSAction({
  required String action,
  required SosIncomingPayload payload,
}) =>
    SosActionHandler.execute(action: action, payload: payload);
