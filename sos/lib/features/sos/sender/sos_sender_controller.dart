import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/app_state_service.dart';
import '../../../core/services/sos_service.dart';
import '../../../routes/app_routes.dart';

/// Sender SOS screen — listens to [sos_requests] + `chats/{sosId}` for the SOS group room.
class SosSenderController extends GetxController {
  SosSenderController(this._appState);

  final AppStateService _appState;

  static const String _defaultHelperAvatar =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuD-C2aGAY6jaCh1Zt-RmRGviHM67zdTde3efxHppZb99pN81Mm_jSUEU3NFUvBPSPn__fOewnhTKmtB2Ir_1pRqUFPYTl4b5d1gYKnE2PCqaZ0eCjfh3CPZEfmeTI6GHaFuJR5O7AU3siDahl20uUjaylQXmoshXfnB_FsB_m6aSv9-lzoNCmvr_q0aTZMUcJf6FA_PZYDtTc9358IhaLoFP7FTZ6q4aRhNooIg6a_LRLEu-0colMingSNhS2lqsBjlr1riPlh4ETHR';

  final Rxn<String> sosStatus = Rxn<String>();

  final bannerTitle = 'SOS ACTIVE: Searching for Helpers...'.obs;
  final bannerSubtitle = 'EMERGENCY SERVICES NOTIFIED'.obs;
  final helpersSectionSubtitle = 'Finding nearby helpers...'.obs;

  final primaryHelperName = RxnString();
  final primaryHelperSubtitle = RxnString();
  final primaryHelperImageUrl = RxnString();

  /// `chats/{sosId}` exists (created with the SOS).
  final chatEnabled = false.obs;

  final isMarkSafeLoading = false.obs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosChatSub;

  String? _sosId;
  String? _lastPrimaryHelperId;
  bool _completed = false;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  bool get canOpenChat {
    final st = sosStatus.value;
    return !_completed &&
        chatEnabled.value &&
        (st == 'ACTIVE' || st == 'SEARCHING');
  }

  @override
  void onInit() {
    super.onInit();
    // Read activeSos synchronously — no reactive writes here.
    final active = _appState.activeSos.value;
    if (active != null) _sosId = active.id;
  }

  @override
  void onReady() {
    super.onReady();
    // onReady() is post-frame safe — Rx writes won't conflict with builds.
    final active = _appState.activeSos.value;
    if (active == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.currentRoute == AppRoutes.sosSender) {
          Get.offAllNamed(AppRoutes.dashboard);
        }
      });
      return;
    }
    _attachSosListener(active.id);
    _attachSosChatListener(active.id);
  }

  void _attachSosListener(String sosId) {
    _sosSub?.cancel();
    _sosSub = _db.collection('sos_requests').doc(sosId).snapshots().listen(
      (snap) {
        if (_completed) return;
        if (!snap.exists || snap.data() == null) {
          Get.snackbar('SOS', 'This SOS is no longer available.');
          _finishSession();
          return;
        }
        final d = snap.data()!;
        final status = d['status'] as String?;
        sosStatus.value = status;

        final primaryId = d['primaryHelperId'];
        final pid = primaryId is String && primaryId.isNotEmpty ? primaryId : null;
        if (pid != _lastPrimaryHelperId) {
          _lastPrimaryHelperId = pid;
          unawaited(_loadPrimaryHelper(pid));
        }

        _applyStatusUi(status);

        switch (status) {
          case 'COMPLETED':
            _finishSession();
            break;
          case 'FAILED':
            _onFailed();
            break;
          default:
            break;
        }
      },
      onError: (Object e, StackTrace st) {
        debugPrint('sos_requests/$sosId snapshot error: $e\n$st');
        Get.snackbar('Network', 'Connection issue. Check your network.');
      },
    );
  }

  void _applyStatusUi(String? status) {
    switch (status) {
      case 'SEARCHING':
        bannerTitle.value = 'Finding nearby helpers...';
        bannerSubtitle.value = 'EMERGENCY SERVICES NOTIFIED';
        helpersSectionSubtitle.value = 'Searching for responders near you';
        break;
      case 'ACTIVE':
        bannerTitle.value = 'SOS ACTIVE: Helper connected';
        bannerSubtitle.value = 'EMERGENCY SERVICES NOTIFIED';
        helpersSectionSubtitle.value = 'Helper assigned — coordinating';
        break;
      case 'FAILED':
        bannerTitle.value = 'No helpers found';
        bannerSubtitle.value = 'You can return home and try again when safe';
        helpersSectionSubtitle.value = 'No responders available for this request';
        chatEnabled.value = false;
        break;
      case 'COMPLETED':
        break;
      default:
        break;
    }
  }

  void _onFailed() {
    Get.snackbar(
      'SOS',
      'No helpers found. Return home to try again when it is safe.',
      duration: const Duration(seconds: 5),
      mainButton: TextButton(
        onPressed: () {
          Get.closeCurrentSnackbar();
          goToDashboardAfterFailed();
        },
        child: const Text('OK'),
      ),
    );
  }

  /// Clears local SOS state and opens dashboard (after FAILED or manual retry).
  void goToDashboardAfterFailed() {
    if (_completed) return;
    _completed = true;
    _sosSub?.cancel();
    _sosChatSub?.cancel();
    _appState.activeSos.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.offAllNamed(AppRoutes.dashboard);
    });
  }

  Future<void> _loadPrimaryHelper(String? helperUid) async {
    if (helperUid == null) {
      primaryHelperName.value = null;
      primaryHelperSubtitle.value = null;
      primaryHelperImageUrl.value = null;
      return;
    }
    try {
      final doc = await _db.collection('users').doc(helperUid).get();
      final data = doc.data();
      if (data == null) {
        primaryHelperName.value = 'Helper';
        primaryHelperSubtitle.value = 'Responder';
        primaryHelperImageUrl.value = _defaultHelperAvatar;
        return;
      }
      final name = data['name'] as String? ?? 'Helper';
      final phone = data['phone'] as String? ?? '';
      primaryHelperName.value = name;
      primaryHelperSubtitle.value =
          phone.isNotEmpty ? 'Guardian • $phone' : 'Guardian certified responder';
      primaryHelperImageUrl.value = _defaultHelperAvatar;
    } catch (e, st) {
      debugPrint('loadPrimaryHelper failed: $e\n$st');
      primaryHelperName.value = 'Helper';
      primaryHelperSubtitle.value = 'Responder';
      primaryHelperImageUrl.value = _defaultHelperAvatar;
    }
  }

  void _attachSosChatListener(String sosId) {
    _sosChatSub?.cancel();
    _sosChatSub = _db.collection('chats').doc(sosId).snapshots().listen(
      (snap) {
        if (_completed) return;
        if (!snap.exists || snap.data() == null) {
          chatEnabled.value = false;
          return;
        }
        chatEnabled.value = true;
        final p = snap.data()!['participants'];
        final n = p is List ? p.length : 0;
        if (n > 1 && sosStatus.value == 'ACTIVE') {
          helpersSectionSubtitle.value =
              n == 2 ? 'You and your helper are in the chat' : '$n people in this SOS chat';
        }
      },
      onError: (Object e, StackTrace st) {
        debugPrint('chats/$sosId snapshot error: $e\n$st');
      },
    );
  }

  void _finishSession() {
    _sosSub?.cancel();
    _sosChatSub?.cancel();
    if (_completed) return;
    _completed = true;
    _appState.activeSos.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.currentRoute == AppRoutes.sosSender) {
        Get.offAllNamed(AppRoutes.dashboard);
      }
    });
  }

  @override
  void onClose() {
    _sosSub?.cancel();
    _sosChatSub?.cancel();
    super.onClose();
  }

  Future<void> markSafe() async {
    if (_completed) return;
    final uid = _auth.currentUser?.uid;
    final active = _appState.activeSos.value;
    final sid = active?.id ?? _sosId;
    if (uid == null || sid == null) return;
    if (!Get.isRegistered<SosService>()) {
      Get.snackbar('Error', 'SOS not ready');
      return;
    }
    _completed = true;
    isMarkSafeLoading.value = true;
    try {
      await Get.find<SosService>().completeSosForSender(uid: uid, sosId: sid);
    } catch (e, st) {
      _completed = false;
      debugPrint('markSafe failed: $e\n$st');
      Get.snackbar('Error', 'Could not mark safe. Try again.');
      return;
    } finally {
      isMarkSafeLoading.value = false;
    }
    _sosSub?.cancel();
    _sosChatSub?.cancel();
    _appState.activeSos.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.offAllNamed(AppRoutes.dashboard);
    });
  }

  void openChat() {
    if (!canOpenChat) {
      Get.snackbar('Chat', 'Chat is not available for this SOS right now.');
      return;
    }
    final sid = _sosId ?? _appState.activeSos.value?.id;
    if (sid == null || sid.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(
        AppRoutes.chat,
        arguments: <String, dynamic>{'sosId': sid},
      );
    });
  }
}
