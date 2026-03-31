import 'dart:async' show unawaited;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:get/get.dart';

import '../../routes/app_routes.dart';

/// In-memory only: Firestore doc id for `sos_groups` (not a schema field on write).
const String _kFirestoreDocId = '__docId';

/// Loads `sos_history` + `sos_groups` for the alert detail screen (schema: sos_firestore_schema.md).
class AlertDetailController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxnString loadError = RxnString();

  final sosId = ''.obs;

  /// Raw `sos_history` document fields (plus [_kFirestoreDocId] = snapshot id).
  final Rxn<Map<String, dynamic>> sosData = Rxn<Map<String, dynamic>>();

  /// Raw `sos_groups` document fields (plus [_kFirestoreDocId] = snapshot id).
  final Rxn<Map<String, dynamic>> groupData = Rxn<Map<String, dynamic>>();

  final senderName = RxnString();
  final helperName = RxnString();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  bool get canOpenChat => sosId.value.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    _parseArgsAndLoad();
  }

  void _parseArgsAndLoad() {
    final raw = Get.arguments;
    String? id;
    if (raw is Map) {
      final v = raw['sosId'];
      if (v is String) id = v;
    }
    if (id == null || id.isEmpty) {
      loadError.value = 'Missing SOS';
      isLoading.value = false;
      return;
    }
    sosId.value = id;
    unawaited(_loadAll(id));
  }

  Future<void> _loadAll(String id) async {
    isLoading.value = true;
    loadError.value = null;
    sosData.value = null;
    groupData.value = null;
    senderName.value = null;
    helperName.value = null;
    try {
      await _loadHistory(id);
      if (sosData.value == null) {
        loadError.value = 'No data found';
        return;
      }
      await _loadGroup(id);
      await _loadUserNames();
    } catch (e, st) {
      debugPrint('AlertDetailController load failed: $e\n$st');
      loadError.value = 'Could not load details';
    } finally {
      isLoading.value = false;
    }
  }

  /// Primary: `where('sosId', isEqualTo: id)`. Fallback: `doc(id)` for legacy rows.
  Future<void> _loadHistory(String id) async {
    final qs = await _db.collection('sos_history').where('sosId', isEqualTo: id).limit(1).get();

    DocumentSnapshot<Map<String, dynamic>>? snap;
    if (qs.docs.isNotEmpty) {
      snap = qs.docs.first;
    } else {
      final byDoc = await _db.collection('sos_history').doc(id).get();
      if (byDoc.exists && byDoc.data() != null) {
        snap = byDoc;
      }
    }

    if (snap == null || !snap.exists) {
      sosData.value = null;
      return;
    }
    final data = snap.data();
    if (data == null) {
      sosData.value = null;
      return;
    }
    final merged = Map<String, dynamic>.from(data);
    merged[_kFirestoreDocId] = snap.id;
    sosData.value = merged;
  }

  Future<void> _loadGroup(String id) async {
    final q = await _db.collection('sos_groups').where('sosId', isEqualTo: id).limit(1).get();
    if (q.docs.isEmpty) {
      groupData.value = null;
      return;
    }
    final doc = q.docs.first;
    final merged = Map<String, dynamic>.from(doc.data());
    merged[_kFirestoreDocId] = doc.id;
    groupData.value = merged;
  }

  Future<void> _loadUserNames() async {
    final s = sosData.value;
    if (s == null) return;

    final sid = s['senderId'];
    final sender = sid is String ? sid : null;
    if (sender != null && sender.isNotEmpty) {
      try {
        final u = await _db.collection('users').doc(sender).get();
        final n = u.data()?['name'];
        if (n is String && n.isNotEmpty) senderName.value = n;
      } catch (_) {}
    }

    final hidRaw = s['helperId'];
    final helper = hidRaw is String ? hidRaw : null;
    if (helper != null && helper.isNotEmpty) {
      try {
        final u = await _db.collection('users').doc(helper).get();
        final n = u.data()?['name'];
        if (n is String && n.isNotEmpty) helperName.value = n;
      } catch (_) {}
    }
  }

  // --- Safe reads from sosData (no null crashes) ---

  String? get _status {
    final v = sosData.value?['status'];
    return v is String ? v : null;
  }

  String? get _senderId {
    final v = sosData.value?['senderId'];
    return v is String ? v : null;
  }

  String? get _helperId {
    final v = sosData.value?['helperId'];
    if (v is String && v.trim().isNotEmpty) return v;
    return null;
  }

  DateTime? _dateAt(String key) {
    final v = sosData.value?[key];
    return _toDate(v);
  }

  static DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  static String? _formatLocation(dynamic raw) {
    if (raw == null) return null;
    if (raw is GeoPoint) {
      return '${raw.latitude.toStringAsFixed(4)}, ${raw.longitude.toStringAsFixed(4)}';
    }
    if (raw is Map) {
      final lat = raw['lat'];
      final lng = raw['lng'];
      if (lat is num && lng is num) {
        return '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
      }
    }
    return null;
  }

  String get statusChipLabel {
    final s = _status ?? '';
    if (s == 'FAILED') return 'FAILED';
    if (s == 'COMPLETED') return 'RESOLVED';
    return s.isEmpty ? '—' : s;
  }

  String get headline {
    final s = _status ?? '';
    if (s == 'FAILED') return 'SOS ended without a match';
    return 'SOS resolved';
  }

  String get description {
    final st = _status ?? '';
    if (st == 'FAILED') {
      return 'No helper was assigned before this SOS closed. You can try again from the dashboard when safe.';
    }
    return 'SOS event details from your history.';
  }

  /// Human-readable incident location for the detail card.
  /// Returns (lat, lng) strings for the detail card, or nulls if unavailable.
  ({String? lat, String? lng}) get incidentLatLng {
    final d = sosData.value;
    if (d == null) return (lat: null, lng: null);

    // Try nested senderLocation map first.
    final sLoc = d['senderLocation'];
    if (sLoc is Map) {
      final la = sLoc['lat'];
      final ln = sLoc['lng'];
      if (la is num && ln is num) {
        return (
          lat: la.toStringAsFixed(5),
          lng: ln.toStringAsFixed(5),
        );
      }
    }

    // Try GeoPoint.
    if (sLoc is GeoPoint) {
      return (
        lat: sLoc.latitude.toStringAsFixed(5),
        lng: sLoc.longitude.toStringAsFixed(5),
      );
    }

    // Try top-level lat / lng fields (written by createSosRequest).
    final lat = d['lat'];
    final lng = d['lng'];
    if (lat is num && lng is num) {
      return (
        lat: lat.toStringAsFixed(5),
        lng: lng.toStringAsFixed(5),
      );
    }

    return (lat: null, lng: null);
  }

  String get durationLabel {
    final a = _dateAt('requestedAt');
    final b = _dateAt('resolvedAt');
    if (a == null || b == null) return '—';
    final diff = b.difference(a);
    if (diff.inMinutes < 1) return '< 1 min';
    if (diff.inHours < 1) return '${diff.inMinutes} min';
    return '${diff.inHours}h ${diff.inMinutes % 60}m';
  }

  String get mapSenderLabel {
    final n = senderName.value;
    if (n != null && n.isNotEmpty) return 'SENDER: ${n.toUpperCase()}';
    final id = _senderId;
    if (id != null && id.length > 6) return 'SENDER: ${id.substring(0, 6)}…';
    if (id != null && id.isNotEmpty) return 'SENDER: $id';
    return 'SENDER';
  }

  String get mapHelperLabel {
    final hid = _helperId;
    if (hid == null) return 'HELPER: —';
    final n = helperName.value;
    if (n != null && n.isNotEmpty) return 'HELPER: ${n.toUpperCase()}';
    final short = hid.length > 8 ? '${hid.substring(0, 6)}…' : hid;
    return 'HELPER: $short';
  }

  bool get hasHelper => _helperId != null;

  bool get statusIsFailed => (_status ?? '') == 'FAILED';

  String _fmtTime(DateTime? t) {
    if (t == null) return '—';
    final l = t.toLocal();
    final h = l.hour;
    final m = l.minute.toString().padLeft(2, '0');
    final ap = h >= 12 ? 'PM' : 'AM';
    final hr = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '$hr:$m $ap';
  }

  String get timelineRequestedSubtitle {
    final t = _dateAt('requestedAt');
    return t == null ? '—' : '${_fmtTime(t)} • Request logged';
  }

  String get timelineAcceptedSubtitle {
    final t = _dateAt('acceptedAt');
    if (t != null) return '${_fmtTime(t)} • Helper assigned';
    if (!hasHelper) return 'No helper responded';
    return '—';
  }

  String get timelineResolvedSubtitle {
    final t = _dateAt('resolvedAt');
    final st = _status ?? '';
    if (t == null) return st.isEmpty ? '—' : st;
    return '${_fmtTime(t)} • ${st == 'FAILED' ? 'Closed' : 'Confirmed safe'}';
  }

  void openChatFromDetail() {
    if (!canOpenChat) {
      Get.snackbar('Chat', 'Chat is not available for this SOS.');
      return;
    }
    final id = sosId.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(
        AppRoutes.chat,
        arguments: <String, dynamic>{'sosId': id},
      );
    });
  }
}
