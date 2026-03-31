import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:get/get.dart';

import '../../core/services/app_state_service.dart';
import '../../routes/app_routes.dart';

enum AlertsFilter { all, sent, received }

/// One row in alerts list — maps from `sos_history` per schema.
class AlertItem {
  AlertItem({
    required this.docId,
    required this.sosId,
    required this.isSent,
    required this.statusRaw,
    required this.requestedAt,
    required this.subtitleLine,
    required this.senderId,
    required this.helperId,
  });

  final String docId;
  final String sosId;
  final bool isSent;
  final String statusRaw;
  final DateTime requestedAt;
  final String subtitleLine;
  /// The uid of the person who sent the SOS (from Firestore).
  final String? senderId;
  /// The uid of the person who received/helped the SOS (from Firestore).
  final String? helperId;

  String get statusBadge => statusRaw == 'FAILED' ? 'Failed' : 'Completed';

  String get timeLabel => _formatTimestamp(requestedAt);

  static String _formatTimestamp(DateTime t) {
    final local = t.toLocal();
    final h = local.hour;
    final m = local.minute.toString().padLeft(2, '0');
    final am = h >= 12 ? 'PM' : 'AM';
    final hr = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '${local.month}/${local.day}/${local.year} • $hr:$m $am';
  }
}

/// Active SOS banner: `users.activeSOSId` + `sos_requests`, or helper via `primaryHelperId`.
class ActiveSosUi {
  ActiveSosUi({
    required this.sosId,
    required this.status,
    required this.isSender,
    this.subtitle,
  });

  final String sosId;
  final String status;
  final bool isSender;
  final String? subtitle;
}

class AlertsController extends GetxController {
  AlertsController(this._appState);

  final AppStateService _appState;

  final filter = AlertsFilter.all.obs;

  final RxList<AlertItem> _historyItems = <AlertItem>[].obs;
  final RxList<AlertItem> displayedAlerts = <AlertItem>[].obs;

  final Rxn<ActiveSosUi> activeSosUi = Rxn<ActiveSosUi>();

  final isLoadingHistory = true.obs;
  final RxnString historyError = RxnString();

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _activeSosSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _helperActiveSub;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _histSentSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _histRecvSub;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _sentDocs = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _recvDocs = [];

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    final uid = _uid;
    if (uid == null) {
      isLoadingHistory.value = false;
      return;
    }

    _userSub = _db.collection('users').doc(uid).snapshots().listen(
      _onUserForActive,
      onError: (Object e, StackTrace st) => debugPrint('alerts user stream: $e\n$st'),
    );

    _histSentSub = _db
        .collection('sos_history')
        .where('senderId', isEqualTo: uid)
        .orderBy('requestedAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
      _onSentHistory,
      onError: (Object e, StackTrace st) {
        debugPrint('sos_history sender: $e\n$st');
        historyError.value = 'Could not load history';
        isLoadingHistory.value = false;
      },
    );

    _histRecvSub = _db
        .collection('sos_history')
        .where('helperId', isEqualTo: uid)
        .orderBy('requestedAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
      _onRecvHistory,
      onError: (Object e, StackTrace st) {
        debugPrint('sos_history helper: $e\n$st');
        historyError.value = 'Could not load history';
        isLoadingHistory.value = false;
      },
    );

    _helperActiveSub = _db
        .collection('sos_requests')
        .where('primaryHelperId', isEqualTo: uid)
        .limit(10)
        .snapshots()
        .listen(
      _onHelperActiveQuery,
      onError: (Object e, StackTrace st) => debugPrint('helper active query: $e\n$st'),
    );
  }

  void _onUserForActive(DocumentSnapshot<Map<String, dynamic>> snap) {
    final uid = _uid;
    if (uid == null) return;

    if (!snap.exists || snap.data() == null) {
      _attachActiveSosListener(null);
      _maybeClearSenderActive();
      return;
    }

    final aid = snap.data()!['activeSOSId'];
    if (aid is String && aid.isNotEmpty) {
      _attachActiveSosListener(aid);
    } else {
      _attachActiveSosListener(null);
      _maybeClearSenderActive();
    }
  }

  void _maybeClearSenderActive() {
    final uid = _uid;
    if (uid == null) return;
    final cur = activeSosUi.value;
    if (cur != null && cur.isSender) {
      activeSosUi.value = null;
    }
  }

  void _attachActiveSosListener(String? sosId) {
    _activeSosSub?.cancel();
    _activeSosSub = null;
    if (sosId == null || sosId.isEmpty) return;

    final uid = _uid;
    if (uid == null) return;

    _activeSosSub = _db.collection('sos_requests').doc(sosId).snapshots().listen(
      (snap) {
        if (!snap.exists || snap.data() == null) {
          activeSosUi.value = null;
          return;
        }
        final d = snap.data()!;
        final status = d['status'] as String? ?? '';
        if (status == 'COMPLETED' || status == 'FAILED') {
          if (activeSosUi.value?.sosId == sosId && activeSosUi.value?.isSender == true) {
            activeSosUi.value = null;
          }
          return;
        }
        final senderId = d['senderId'] as String?;
        final isSender = senderId == uid;
        if (!isSender) {
          return;
        }
        final lat = d['lat'];
        final lng = d['lng'];
        String? sub;
        if (lat is num && lng is num) {
          sub = 'Last location • ${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}';
        }
        activeSosUi.value = ActiveSosUi(
          sosId: sosId,
          status: status,
          isSender: true,
          subtitle: sub,
        );
      },
      onError: (Object e, StackTrace st) => debugPrint('active sos: $e\n$st'),
    );
  }

  void _onHelperActiveQuery(QuerySnapshot<Map<String, dynamic>> snap) {
    final uid = _uid;
    if (uid == null) return;

    final existing = activeSosUi.value;
    if (existing != null && existing.isSender) return;

    QueryDocumentSnapshot<Map<String, dynamic>>? pick;
    for (final d in snap.docs) {
      final st = d.data()['status'] as String? ?? '';
      if (st != 'COMPLETED' && st != 'FAILED') {
        pick = d;
        break;
      }
    }

    if (pick == null) {
      final cur = activeSosUi.value;
      if (cur != null && !cur.isSender) {
        activeSosUi.value = null;
      }
      return;
    }

    final d = pick.data();
    final status = d['status'] as String? ?? '';

    activeSosUi.value = ActiveSosUi(
      sosId: pick.id,
      status: status,
      isSender: false,
      subtitle: 'You are responding as helper',
    );
  }

  void _onSentHistory(QuerySnapshot<Map<String, dynamic>> snap) {
    _sentDocs = snap.docs;
    _mergeHistory();
  }

  void _onRecvHistory(QuerySnapshot<Map<String, dynamic>> snap) {
    _recvDocs = snap.docs;
    _mergeHistory();
  }

  void _mergeHistory() {
    final uid = _uid;
    if (uid == null) return;

    final byId = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    for (final d in _sentDocs) {
      byId[d.id] = d;
    }
    for (final d in _recvDocs) {
      byId[d.id] = d;
    }

    final items = byId.values
        .map((d) => _docToAlertItem(d, uid))
        // Only show records where this user was actually the sender OR the helper.
        .where((item) => item.senderId == uid || item.helperId == uid)
        .toList()
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

    _historyItems.assignAll(items);
    isLoadingHistory.value = false;
    historyError.value = null;
    _applyFilter();
  }

  AlertItem _docToAlertItem(QueryDocumentSnapshot<Map<String, dynamic>> doc, String uid) {
    final data = doc.data();
    final sosId = data['sosId'] as String? ?? '';
    final type = data['type'] as String?;
    final senderId = data['senderId'] as String?;
    final helperId = data['helperId'] as String?;
    final bool isSent;
    if (type == 'SENT') {
      isSent = true;
    } else if (type == 'RECEIVED') {
      isSent = false;
    } else {
      // Fall back to comparing senderId field.
      isSent = senderId == uid;
    }

    final status = data['status'] as String? ?? 'COMPLETED';
    final ts = data['requestedAt'];
    var req = DateTime.fromMillisecondsSinceEpoch(0);
    if (ts is Timestamp) {
      req = ts.toDate();
    }

    String subtitle = '';
    final sLoc = data['senderLocation'];
    final hLoc = data['helperLocation'];
    if (isSent && sLoc is Map) {
      final lat = sLoc['lat'];
      final lng = sLoc['lng'];
      if (lat is num && lng is num) {
        subtitle = 'Location • ${lat.toStringAsFixed(2)}, ${lng.toStringAsFixed(2)}';
      }
    } else if (!isSent && hLoc is Map) {
      final lat = hLoc['lat'];
      final lng = hLoc['lng'];
      if (lat is num && lng is num) {
        subtitle = 'Helper at • ${lat.toStringAsFixed(2)}, ${lng.toStringAsFixed(2)}';
      }
    }
    if (subtitle.isEmpty) {
      subtitle = isSent ? 'SOS you sent' : 'SOS you helped with';
    }

    return AlertItem(
      docId: doc.id,
      sosId: sosId.isNotEmpty ? sosId : doc.id,
      isSent: isSent,
      statusRaw: status,
      requestedAt: req,
      subtitleLine: subtitle,
      senderId: senderId,
      helperId: helperId,
    );
  }

  void setFilter(AlertsFilter f) {
    filter.value = f;
    _applyFilter();
  }

  void _applyFilter() {
    switch (filter.value) {
      case AlertsFilter.all:
        displayedAlerts.assignAll(_historyItems);
        break;
      case AlertsFilter.sent:
        displayedAlerts.assignAll(_historyItems.where((e) => e.isSent));
        break;
      case AlertsFilter.received:
        displayedAlerts.assignAll(_historyItems.where((e) => !e.isSent));
        break;
    }
  }

  void openDetail(AlertItem item) {
    Get.toNamed(AppRoutes.alertDetail, arguments: <String, dynamic>{
      'sosId': item.sosId,
      'alertItem': item,
    });
  }

  void openActiveSosFlow() {
    final a = activeSosUi.value;
    if (a == null) return;
    if (a.isSender) {
      _appState.activeSos.value = ActiveSos(id: a.sosId, role: SosRole.sender);
      Get.toNamed(AppRoutes.sosSender);
    } else {
      _appState.activeSos.value = ActiveSos(id: a.sosId, role: SosRole.helper);
      Get.toNamed(AppRoutes.sosHelper);
    }
  }

  void goDashboardFromActive() {
    Get.offAllNamed(AppRoutes.dashboard);
  }

  @override
  void onClose() {
    _userSub?.cancel();
    _activeSosSub?.cancel();
    _helperActiveSub?.cancel();
    _histSentSub?.cancel();
    _histRecvSub?.cancel();
    super.onClose();
  }
}
