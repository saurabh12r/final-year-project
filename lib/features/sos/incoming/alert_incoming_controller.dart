import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show Navigator, WidgetsBinding;
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../../../core/services/app_state_service.dart';
import '../../../core/services/sos_chat_service.dart';
import '../../../core/services/sos_service.dart';
import '../../../routes/app_routes.dart';

/// Helper flow for incoming SOS (FCM → this screen → Firestore `sos_responses`).
class AlertIncomingController extends GetxController {
  AlertIncomingController(this._appState);

  final AppStateService _appState;

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final sosId = ''.obs;
  final senderId = RxnString();
  final lat = Rxn<double>();
  final lng = Rxn<double>();

  /// Last fix from [Geolocator.getCurrentPosition] (for distance math).
  final helperLat = Rxn<double>();
  final helperLng = Rxn<double>();

  /// `X.X km` — always km with one decimal, per spec.
  final distanceLabel = '—'.obs;

  /// `N mins` — whole minutes from driving ETA, per spec.
  final etaLabel = '—'.obs;

  /// Uppercase name for headline (falls back until loaded).
  final senderHeadlineName = 'SOMEONE'.obs;

  /// Short line for the status chip (e.g. IMMEDIATE DANGER).
  final statusChipText = 'IMMEDIATE DANGER'.obs;

  /// Prevents duplicate Accept / Reject / timeout writes.
  final isProcessing = false.obs;

  final hasResponded = false.obs;
  final sosClosed = false.obs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosSub;
  Timer? _responseTimeoutTimer;
  Timer? _distanceRefreshTimer;

  static const Duration _kResponseWindow = Duration(seconds: 60);
  static const Duration _kDistanceRefreshInterval = Duration(seconds: 25);

  static const double _kEtaSpeedKmh = 40;

  String _normStatus(dynamic v) => v?.toString().trim().toUpperCase() ?? '';

  void _popIncomingOrDashboard() {
    final ctx = Get.context;
    if (ctx != null && Navigator.of(ctx).canPop()) {
      Navigator.of(ctx).pop();
    } else {
      Get.offAllNamed(AppRoutes.dashboard);
    }
  }

  @override
  void onInit() {
    super.onInit();
    _parseArguments();
    if (sosId.value.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!isClosed) {
          Get.snackbar('SOS', 'Invalid alert: missing SOS id.');
          Get.back<void>();
        }
      });
      return;
    }

    unawaited(_refreshDistanceEta());
    _distanceRefreshTimer = Timer.periodic(_kDistanceRefreshInterval, (_) {
      if (hasResponded.value || sosClosed.value || isClosed) return;
      unawaited(_refreshDistanceEta());
    });

    unawaited(_loadSenderHeadlineName());
    _attachSosListener();
    _startResponseWindowTimer();
  }

  @override
  void onClose() {
    _sosSub?.cancel();
    _responseTimeoutTimer?.cancel();
    _distanceRefreshTimer?.cancel();
    super.onClose();
  }

  void _parseArguments() {
    final raw = Get.arguments;
    if (raw is! Map) return;
    final id = raw['sosId'];
    if (id != null) sosId.value = id.toString();
    final sid = raw['senderId'];
    if (sid != null && sid.toString().isNotEmpty) {
      senderId.value = sid.toString();
    }
    lat.value = _parseDouble(raw['lat']);
    lng.value = _parseDouble(raw['lng']);
  }

  double? _parseDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  Future<void> _loadSenderHeadlineName() async {
    final sid = senderId.value;
    if (sid == null || sid.isEmpty) return;
    try {
      final u = await _db.collection('users').doc(sid).get();
      final n = u.data()?['name'];
      if (n is String && n.trim().isNotEmpty) {
        senderHeadlineName.value = n.trim().toUpperCase();
      }
    } catch (e, st) {
      debugPrint('sender name load: $e\n$st');
    }
  }

  Future<void> _refreshDistanceEta() async {
    final la = lat.value;
    final ln = lng.value;
    if (la == null || ln == null) return;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      final helperLatVal = position.latitude;
      final helperLngVal = position.longitude;
      helperLat.value = helperLatVal;
      helperLng.value = helperLngVal;

      final distanceMeters = Geolocator.distanceBetween(
        helperLatVal,
        helperLngVal,
        la,
        ln,
      );
      final distanceKm = distanceMeters / 1000.0;

      distanceLabel.value = '${distanceKm.toStringAsFixed(1)} km';

      final etaMinutes = (distanceKm / _kEtaSpeedKmh) * 60.0;
      etaLabel.value = '${etaMinutes.toStringAsFixed(0)} mins';
    } catch (e, st) {
      debugPrint('distance/eta failed: $e\n$st');
    }
  }

  void _setStatusChipFromFirestore(String? status) {
    switch (status) {
      case 'SEARCHING':
        statusChipText.value = 'IMMEDIATE DANGER';
        break;
      case 'ACTIVE':
        statusChipText.value = 'HELP IN PROGRESS';
        break;
      case 'FAILED':
      case 'CANCELLED':
        statusChipText.value = 'ENDED';
        break;
      case 'COMPLETED':
        statusChipText.value = 'COMPLETED';
        break;
      default:
        if (status != null && status.isNotEmpty) {
          statusChipText.value = status;
        }
    }
  }

  void _attachSosListener() {
    final id = sosId.value;
    if (id.isEmpty) return;
    _sosSub = _db.collection('sos_requests').doc(id).snapshots().listen(
          (snap) {
        if (!snap.exists) {
          sosClosed.value = true;
          _disableAndMaybePop('This SOS is no longer active.');
          return;
        }
        final d = snap.data();
        if (d == null) return;
        final status = _normStatus(d['status']);
        _setStatusChipFromFirestore(status.isEmpty ? null : status);

        if (status == 'FAILED' || status == 'COMPLETED' || status == 'CANCELLED') {
          sosClosed.value = true;
          _disableAndMaybePop('This SOS has ended.');
          return;
        }
        if (status == 'ACTIVE') {
          final helper = d['primaryHelperId']?.toString();
          final uid = _auth.currentUser?.uid;
          if (helper != null && helper.isNotEmpty && uid != null && helper != uid) {
            sosClosed.value = true;
            _disableAndMaybePop('Another guardian accepted this SOS.');
          }
        }
      },
      onError: (Object e, StackTrace st) => debugPrint('sos_requests listen: $e\n$st'),
    );
  }

  // FIX: defer navigation to the next frame so any in-progress pointer event
  // (hit-test) finishes before the new Scaffold is mounted and laid out.
  void _disableAndMaybePop(String message) {
    sosClosed.value = true;
    Get.snackbar('SOS', message);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _popIncomingOrDashboard();
    });
  }

  void _startResponseWindowTimer() {
    _responseTimeoutTimer?.cancel();
    _responseTimeoutTimer = Timer(_kResponseWindow, () async {
      if (hasResponded.value || sosClosed.value) return;
      final ok = await _submitResponse('TIMEOUT');
      if (ok) {
        // FIX: defer navigation after timeout response write.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _popIncomingOrDashboard();
        });
      }
    });
  }

  Future<bool> _alreadyHasResponse(String uid) async {
    try {
      final q = await _db
          .collection('sos_responses')
          .where('sosId', isEqualTo: sosId.value)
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

  Future<bool> _submitResponse(String response) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || sosId.value.isEmpty) return false;
    if (hasResponded.value || sosClosed.value) return false;
    if (isProcessing.value) return false;

    if (await _alreadyHasResponse(uid)) {
      hasResponded.value = true;
      Get.snackbar('SOS', 'You already responded to this request.');
      return false;
    }

    isProcessing.value = true;
    try {
      await _db.collection('sos_responses').add(<String, dynamic>{
        'sosId': sosId.value,
        'userId': uid,
        'response': response,
        'createdAt': FieldValue.serverTimestamp(),
        'respondedAt': FieldValue.serverTimestamp(),
      });
      hasResponded.value = true;
      _responseTimeoutTimer?.cancel();
      return true;
    } catch (e, st) {
      debugPrint('sos_responses add failed: $e\n$st');
      Get.snackbar('SOS', 'Could not send response. Check connection and try again.');
      return false;
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> acceptSOS() async {
    if (hasResponded.value || sosClosed.value || isProcessing.value) return;
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final active = _appState.activeSos.value;
    if (active != null && active.id != sosId.value) {
      Get.snackbar('SOS', 'Finish your current SOS first.');
      return;
    }

    if (isProcessing.value) return;
    isProcessing.value = true;

    try {
      final sosRef = _db.collection('sos_requests').doc(sosId.value);
      final responseRef = _db.collection('sos_responses').doc();

      // FIX: use a transaction to atomically check status and write both
      // sos_requests (status + primaryHelperId) and sos_responses together,
      // preventing two helpers from both passing the SEARCHING check.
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
          'sosId': sosId.value,
          'userId': uid,
          'response': 'ACCEPTED',
          'createdAt': FieldValue.serverTimestamp(),
          'respondedAt': FieldValue.serverTimestamp(),
        });
      });

      hasResponded.value = true;
      _responseTimeoutTimer?.cancel();
      _appState.activeSos.value = ActiveSos(id: sosId.value, role: SosRole.helper);

      await SosChatService.instance.addParticipant(sosId: sosId.value, userId: uid);

      if (Get.isRegistered<SosService>()) {
        Get.find<SosService>().watchHelperAssignment(uid);
      }

      // FIX: defer navigation to the next frame so the current pointer event
      // (finger still down) finishes its hit-test before the new Scaffold
      // (sosHelper) is mounted — prevents "hit test on unlaid-out RenderStack".
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.offAllNamed(
          AppRoutes.sosHelper,
          arguments: <String, dynamic>{'sosId': sosId.value},
        );
      });
    } catch (e, st) {
      debugPrint('acceptSOS failed: $e\n$st');
      Get.snackbar(
        'SOS',
        e is Exception
            ? e.toString().replaceFirst('Exception: ', '')
            : 'Could not accept. Try again.',
      );
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> rejectSOS() async {
    if (hasResponded.value || sosClosed.value || isProcessing.value) return;
    final ok = await _submitResponse('DECLINED');
    if (ok) {
      // FIX: defer navigation to the next frame for the same reason as acceptSOS.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _popIncomingOrDashboard();
      });
    }
  }
}