import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart' show Colors;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:get/get.dart';

import '../../core/services/app_state_service.dart';
import '../../core/services/ble_connection_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/safety_foreground_service.dart';
import '../../core/services/sos_alert_check.dart';
import '../../core/services/sos_service.dart';
import '../../routes/app_routes.dart';
import 'presentation/ble_scan_bottom_sheet.dart';

class DashboardController extends GetxController {
  DashboardController(this._appState);

  final AppStateService _appState;

  final Rxn<Map<String, dynamic>> userData = Rxn<Map<String, dynamic>>();
  final RxBool isLoadingUser = true.obs;
  final RxBool isCreatingSos = false.obs;

  /// First entry in `users/{uid}.emergencyContacts` — `{ name, phone }` per signup.
  final RxnString emergencyContactName = RxnString();
  final RxnString emergencyContactPhone = RxnString();

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosSub;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String? get _uid => _auth.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    final uid = _uid;
    if (uid == null) {
      isLoadingUser.value = false;
      _clearEmergencyContact();
      return;
    }

    _userSub = _firestore.collection('users').doc(uid).snapshots().listen(
      _onUserSnapshot,
      onError: (Object e, StackTrace st) {
        debugPrint('users/$uid snapshot error: $e\n$st');
        isLoadingUser.value = false;
      },
    );

    if (Get.isRegistered<SosService>()) {
      Get.find<SosService>().watchHelperAssignment(uid);
    }
  }

  void _onUserSnapshot(DocumentSnapshot<Map<String, dynamic>> snap) {
    isLoadingUser.value = false;
    if (!snap.exists || snap.data() == null) {
      userData.value = null;
      _clearEmergencyContact();
      return;
    }
    final data = snap.data()!;
    userData.value = data;
    _syncEmergencyContactFromUser(data);

    final aid = data['activeSOSId'];
    if (aid is String && aid.isNotEmpty) {
      _appState.activeSos.value = ActiveSos(id: aid, role: SosRole.sender);
      _attachSosRequestListener(aid);
      if (!isCreatingSos.value && Get.currentRoute == AppRoutes.dashboard) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (Get.currentRoute == AppRoutes.dashboard) {
            Get.offAllNamed(AppRoutes.sosSender);
          }
        });
      }
    } else {
      _sosSub?.cancel();
      _sosSub = null;
      _appState.activeSos.value = null;
    }
  }

  void _attachSosRequestListener(String sosId) {
    _sosSub?.cancel();
    _sosSub = _firestore.collection('sos_requests').doc(sosId).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) return;
        final d = snap.data()!;
        final status = d['status'] as String?;
        switch (status) {
          case 'COMPLETED':
            _appState.activeSos.value = null;
            break;
          default:
            break;
        }
      },
      onError: (Object e, StackTrace st) {
        debugPrint('sos_requests/$sosId snapshot error: $e\n$st');
      },
    );
  }

  @override
  void onReady() {
    super.onReady();

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      SafetyForegroundService.ensureInitialized();
      unawaited(SafetyForegroundService.start());
    }

    if (Get.isRegistered<LocationService>()) {
      unawaited(Get.find<LocationService>().startTracking());
    }

    // Check for any SEARCHING SOS the user hasn't responded to yet.
    unawaited(SosAlertCheck.run());
  }

  @override
  void onClose() {
    _userSub?.cancel();
    _sosSub?.cancel();
    super.onClose();
  }

  /// Creates SOS in Firestore + updates user, then opens sender flow.
  Future<void> startSosSender() async {
    final uid = _uid;
    if (uid == null) {
      Get.snackbar('Error', 'Not signed in');
      return;
    }

    final cached = userData.value?['activeSOSId'];
    if (cached is String && cached.isNotEmpty) {
      Get.snackbar('SOS', 'An SOS is already active');
      return;
    }
    try {
      final fresh = await _firestore.collection('users').doc(uid).get();
      final aid = fresh.data()?['activeSOSId'];
      if (aid is String && aid.isNotEmpty) {
        Get.snackbar('SOS', 'An SOS is already active');
        return;
      }
    } catch (e, st) {
      debugPrint('startSosSender user read failed: $e\n$st');
      Get.snackbar('Error', 'Could not verify SOS state');
      return;
    }
    if (_appState.activeSos.value != null) {
      Get.snackbar('SOS', 'An SOS is already active');
      return;
    }
    if (_sosService == null) {
      Get.snackbar('Error', 'SOS not ready');
      return;
    }

    isCreatingSos.value = true;
    try {
      final location = Get.find<LocationService>();
      final pos = await location.getCurrentPosition();
      if (pos == null) {
        Get.snackbar('Location', 'Could not get current location');
        return;
      }

      final sosId = await _sosService!.createSosRequest(
        senderId: uid,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      if (sosId == null) {
        Get.snackbar('Error', 'Could not create SOS. Check connection.');
        return;
      }

      await _sosService!.setUserActiveSosId(uid, sosId);
      _appState.activeSos.value = ActiveSos(id: sosId, role: SosRole.sender);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.currentRoute == AppRoutes.dashboard) {
          Get.toNamed(AppRoutes.sosSender);
        }
      });
    } catch (e, st) {
      debugPrint('startSosSender failed: $e\n$st');
      Get.snackbar('Error', 'Could not start SOS');
    } finally {
      isCreatingSos.value = false;
    }
  }

  SosService? get _sosService => Get.isRegistered<SosService>() ? Get.find<SosService>() : null;

  void _clearEmergencyContact() {
    emergencyContactName.value = null;
    emergencyContactPhone.value = null;
  }

  void _syncEmergencyContactFromUser(Map<String, dynamic> data) {
    _clearEmergencyContact();
    final raw = data['emergencyContacts'];
    if (raw is! List || raw.isEmpty) return;
    final first = raw.first;
    if (first is! Map) return;
    final n = first['name'];
    final p = first['phone'];
    if (n is String && n.trim().isNotEmpty) {
      emergencyContactName.value = n.trim();
    }
    if (p is String && p.trim().isNotEmpty) {
      emergencyContactPhone.value = p.trim();
    }
  }

  void openProfile() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.offAllNamed(AppRoutes.profile);
    });
  }

  void openAlerts() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(AppRoutes.alerts);
    });
  }

  void openBleScanner() {
    Get.bottomSheet<void>(
      const BleScanBottomSheet(),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
    ).then((_) {
      if (Get.isRegistered<BleConnectionService>()) {
        unawaited(Get.find<BleConnectionService>().stopScan());
      }
    });
  }
}
