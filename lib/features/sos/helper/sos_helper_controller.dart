import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/app_state_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/sos_service.dart';
import '../../../routes/app_routes.dart';

/// Helper route: real-time `sos_requests` + sender `users` location, distance/ETA, map, chat, resolve.
class SosHelperController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AppStateService get _appState => Get.find<AppStateService>();
  LocationService get _location => Get.find<LocationService>();
  SosService? get _sosService => Get.isRegistered<SosService>() ? Get.find<SosService>() : null;

  final sosId = ''.obs;
  final senderId = RxnString();
  final senderName = 'Victim'.obs;
  final senderPhone = RxnString();
  final senderPhotoUrl = RxnString();

  /// Target card line under name (status + phone / live location).
  final targetCardSubtitle = 'Loading…'.obs;

  /// Chat card secondary line (member count from `chats/{sosId}.participants`).
  final chatMembersLabel = '…'.obs;

  /// Logged-in helper (header avatar / optional future use).
  final helperAvatarUrl = RxnString();

  final sosLat = Rxn<double>();
  final sosLng = Rxn<double>();
  final senderLiveLat = Rxn<double>();
  final senderLiveLng = Rxn<double>();

  final sosStatus = RxnString();
  final isTerminal = false.obs;
  final isResolving = false.obs;

  final distanceLine = '—'.obs;
  final etaMinutesLine = '—'.obs;
  final enRouteBannerText = 'EN ROUTE — …'.obs;

  final chatEnabled = false.obs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _senderUserSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sosChatSub;
  Worker? _posWorker;

  final groupMemberCount = 0.obs;

  static const double _walkMps = 1.4;

  @override
  void onInit() {
    super.onInit();
    // Resolve the SOS ID first — pure read, no reactive writes.
    _resolveSosId();
  }

  @override
  void onReady() {
    super.onReady();
    // onReady() is called via addPostFrameCallback — safe to change Rx values
    // and navigate without triggering "setState() called during build".
    if (sosId.value.isEmpty) {
      Get.snackbar('SOS', 'Missing SOS');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.offAllNamed(AppRoutes.dashboard);
      });
      return;
    }

    // Safe to write Rx values here — first frame is already committed.
    _appState.activeSos.value = ActiveSos(id: sosId.value, role: SosRole.helper);

    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      _sosService?.watchHelperAssignment(uid);
    }

    unawaited(_location.startTracking());
    unawaited(_loadHelperHeaderProfile());

    _attachSosListener();
    _attachSosChatListener();
    _attachPositionWorker();
  }

  Future<void> _loadHelperHeaderProfile() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      final u = await _db.collection('users').doc(uid).get();
      final d = u.data();
      if (d == null) return;
      final ph = d['photoUrl'] ?? d['avatarUrl'] ?? d['photoURL'];
      if (ph is String && ph.trim().isNotEmpty) {
        helperAvatarUrl.value = ph.trim();
      }
    } catch (e, st) {
      debugPrint('helper profile: $e\n$st');
    }
  }

  void _syncTargetAndChatLabels() {
    final st = sosStatus.value ?? '';
    String statusPart;
    switch (st) {
      case 'ACTIVE':
        statusPart = 'Active emergency';
        break;
      case 'SEARCHING':
        statusPart = 'SOS — finding responders';
        break;
      case 'FAILED':
      case 'COMPLETED':
        statusPart = 'SOS ended';
        break;
      default:
        statusPart = st.isEmpty ? 'SOS active' : st;
    }
    final phone = senderPhone.value;
    if (phone != null && phone.isNotEmpty) {
      targetCardSubtitle.value = '$statusPart • $phone';
    } else {
      targetCardSubtitle.value = '$statusPart • Live location shared';
    }

    final n = groupMemberCount.value;
    if (n <= 0) {
      chatMembersLabel.value = 'Group opens when chat is ready';
    } else {
      chatMembersLabel.value =
          n == 1 ? '1 person in this SOS' : '$n people in this SOS';
    }
  }

  void _resolveSosId() {
    final raw = Get.arguments;
    if (raw is Map && raw['sosId'] != null) {
      sosId.value = raw['sosId'].toString();
      return;
    }
    final active = _appState.activeSos.value;
    if (active != null && active.role == SosRole.helper) {
      sosId.value = active.id;
    }
  }

  void _attachSosListener() {
    final id = sosId.value;
    _sosSub?.cancel();
    _sosSub = _db.collection('sos_requests').doc(id).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) {
          _exitHelperFlow('This SOS is no longer available.');
          return;
        }
        final d = snap.data()!;
        sosStatus.value = d['status'] as String?;
        _syncTargetAndChatLabels();

        final st = sosStatus.value ?? '';
        if (st == 'FAILED' || st == 'COMPLETED') {
          isTerminal.value = true;
          _exitHelperFlow(
            st == 'COMPLETED' ? 'SOS completed.' : 'SOS was cancelled or ended.',
          );
          return;
        }

        final lat = _readDouble(d['lat']);
        final lng = _readDouble(d['lng']);
        if (lat != null && lng != null) {
          sosLat.value = lat;
          sosLng.value = lng;
        }

        final sid = d['senderId'];
        if (sid is String && sid.isNotEmpty && senderId.value != sid) {
          senderId.value = sid;
          _attachSenderUserListener(sid);
          unawaited(_loadSenderName(sid));
        }

        _recalcDistanceEta();
      },
      onError: (Object e, StackTrace st) => debugPrint('sos_requests listen: $e\n$st'),
    );
  }

  void _attachSenderUserListener(String uid) {
    _senderUserSub?.cancel();
    _senderUserSub = _db.collection('users').doc(uid).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) return;
        final data = snap.data()!;
        final n = data['name'];
        if (n is String && n.trim().isNotEmpty) {
          senderName.value = n.trim();
        }
        final p = data['phone'];
        if (p is String && p.trim().isNotEmpty) {
          senderPhone.value = p.trim();
        }
        final photo = data['photoUrl'] ?? data['avatarUrl'] ?? data['photoURL'];
        if (photo is String && photo.trim().isNotEmpty) {
          senderPhotoUrl.value = photo.trim();
        } else {
          senderPhotoUrl.value = null;
        }
        _syncTargetAndChatLabels();

        final loc = data['location'];
        if (loc is Map) {
          final la = _readDouble(loc['lat']);
          final ln = _readDouble(loc['lng']);
          if (la != null && ln != null) {
            senderLiveLat.value = la;
            senderLiveLng.value = ln;
            _recalcDistanceEta();
          }
        }
      },
      onError: (Object e, StackTrace st) => debugPrint('sender user listen: $e\n$st'),
    );
  }

  Future<void> _loadSenderName(String uid) async {
    try {
      final u = await _db.collection('users').doc(uid).get();
      final data = u.data();
      if (data == null) return;
      final n = data['name'];
      if (n is String && n.trim().isNotEmpty) {
        senderName.value = n.trim();
      }
      final p = data['phone'];
      if (p is String && p.trim().isNotEmpty) {
        senderPhone.value = p.trim();
      }
      final photo = data['photoUrl'] ?? data['avatarUrl'] ?? data['photoURL'];
      if (photo is String && photo.trim().isNotEmpty) {
        senderPhotoUrl.value = photo.trim();
      }
      _syncTargetAndChatLabels();
    } catch (_) {}
  }

  void _attachPositionWorker() {
    _posWorker?.dispose();
    _posWorker = ever<Position?>(_location.lastPosition, (_) => _recalcDistanceEta());
  }

  double? _readDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  double? get _senderTargetLat => senderLiveLat.value ?? sosLat.value;
  double? get _senderTargetLng => senderLiveLng.value ?? sosLng.value;

  void _recalcDistanceEta() {
    final tLat = _senderTargetLat;
    final tLng = _senderTargetLng;
    final pos = _location.lastPosition.value;
    if (tLat == null || tLng == null || pos == null) {
      distanceLine.value = '—';
      etaMinutesLine.value = '—';
      enRouteBannerText.value = 'EN ROUTE — location updating…';
      return;
    }
    final meters = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      tLat,
      tLng,
    );
    if (meters >= 1000) {
      distanceLine.value = '${(meters / 1000).toStringAsFixed(1)} km';
    } else {
      distanceLine.value = '${meters.round()} m';
    }
    final walkSec = (meters / _walkMps).round();
    final mins = (walkSec / 60).ceil().clamp(1, 999);
    etaMinutesLine.value = '~$mins min';
    final shortName = senderName.value.length > 12 ? '${senderName.value.substring(0, 12)}…' : senderName.value;
    enRouteBannerText.value =
        'EN ROUTE TO $shortName — ${distanceLine.value} away • ${etaMinutesLine.value} ETA';
  }

  void _attachSosChatListener() {
    final id = sosId.value;
    if (id.isEmpty) return;
    _sosChatSub?.cancel();
    _sosChatSub = _db.collection('chats').doc(id).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) {
          chatEnabled.value = false;
          groupMemberCount.value = 0;
          _syncTargetAndChatLabels();
          return;
        }
        chatEnabled.value = true;
        final p = snap.data()!['participants'];
        groupMemberCount.value = p is List ? p.length : 0;
        _syncTargetAndChatLabels();
      },
      onError: (Object e, StackTrace st) => debugPrint('chats/$id listen: $e\n$st'),
    );
  }

  Future<void> openExternalMap() async {
    final lat = _senderTargetLat;
    final lng = _senderTargetLng;
    if (lat == null || lng == null) {
      Get.snackbar('Map', 'Sender location not available yet.');
      return;
    }
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${lat.toString()},${lng.toString()}',
    );
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        Get.snackbar('Map', 'Could not open maps app.');
      }
    } catch (e, st) {
      debugPrint('launchUrl failed: $e\n$st');
      Get.snackbar('Map', 'Could not open maps.');
    }
  }

  void openChat() {
    if (isTerminal.value) return;
    final id = sosId.value;
    if (id.isEmpty) return;
    if (!chatEnabled.value) {
      Get.snackbar('Chat', 'Chat is not ready yet.');
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(
        AppRoutes.chat,
        arguments: <String, dynamic>{'sosId': id},
      );
    });
  }

  Future<void> markResolved() async {
    if (isTerminal.value || isResolving.value) return;
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final id = sosId.value;
    if (id.isEmpty) return;

    isResolving.value = true;
    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          final batch = _db.batch();
          batch.update(_db.collection('sos_requests').doc(id), <String, dynamic>{
            'status': 'COMPLETED',
            'resolvedAt': FieldValue.serverTimestamp(),
          });
          batch.set(
            _db.collection('users').doc(uid),
            <String, dynamic>{
              'isAvailable': true,
              'activeSOSId': null,
            },
            SetOptions(merge: true),
          );
          await batch.commit();
          isTerminal.value = true;
          _appState.activeSos.value = null;
          _sosService?.stopHelperAssignmentWatch();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Get.offAllNamed(AppRoutes.dashboard);
          });
          return;
        } catch (e, st) {
          debugPrint('markResolved attempt $attempt: $e\n$st');
          if (attempt == 2) {
            Get.snackbar('SOS', 'Could not mark resolved. Try again.');
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      }
    } finally {
      isResolving.value = false;
    }
  }

  void _exitHelperFlow(String message) {
    if (isTerminal.value) return; // already exiting, avoid duplicate nav
    isTerminal.value = true;
    _appState.activeSos.value = null;
    _sosService?.stopHelperAssignmentWatch();
    Get.snackbar('SOS', message);
    // Defer navigation to the next frame — Firestore listeners can fire
    // mid-build and a synchronous Get.offAllNamed here causes
    // "setState() called during build" in nested Obx widgets.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.currentRoute != AppRoutes.dashboard) {
        Get.offAllNamed(AppRoutes.dashboard);
      }
    });
  }

  @override
  void onClose() {
    _sosSub?.cancel();
    _senderUserSub?.cancel();
    _sosChatSub?.cancel();
    _posWorker?.dispose();
    super.onClose();
  }
}
