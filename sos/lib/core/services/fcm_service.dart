import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../firebase_options.dart';
import '../../routes/app_routes.dart';
import 'app_state_service.dart';
import 'sos_fcm_payload.dart';
import 'sos_incoming_payload.dart';
import 'sos_local_notifications.dart';

/// Top-level FCM background handler — data-only SOS → local notification (actions → [handleSOSAction]).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  final data = Map<String, dynamic>.from(message.data);
  if (kDebugMode) {
    debugPrint('[FCM][BG] id=${message.messageId} data=$data');
  }
  if (!isSosFcmDataMessage(data)) {
    return;
  }
  final p = SosIncomingPayload.tryParse(data);
  if (p != null) {
    await SosLocalNotifications.showSosAlert(p, isBackground: true);
  }
}

/// FCM: incoming SOS data → local notification with ACCEPT/DECLINE (same actions as in-app).
class FcmService extends GetxService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Prevents duplicate handling of the same FCM (foreground + opened + retry).
  final Set<String> _handledMessageIds = <String>{};

  static const int _kMaxHandledIds = 200;

  Map<String, String>? _pendingIncoming;

  @override
  void onInit() {
    super.onInit();
    // Initialize FCM immediately upon service registration.
    unawaited(_initAsync());
  }

  Future<void> _initAsync() async {
    try {
      await SosLocalNotifications.init(isBackground: false);
    } catch (e, st) {
      debugPrint('SosLocalNotifications.init error: $e\n$st');
    }

    try {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e, st) {
      debugPrint('FCM setForegroundNotificationPresentationOptions: $e\n$st');
    }

    try {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('FCM requestPermission error: $e');
    }

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_onRemoteMessage(initial));
      });
    }

    FirebaseMessaging.onMessageOpenedApp.listen(
      (m) => unawaited(_onRemoteMessage(m)),
    );
    FirebaseMessaging.onMessage.listen(
      (m) => unawaited(_onRemoteMessage(m)),
    );
  }

  Future<void> _onRemoteMessage(RemoteMessage message) async {
    if (kDebugMode) {
      debugPrint('FCM: id=${message.messageId} data=${message.data}');
    }

    if (!_markHandledIfNew(message)) return;

    final data = Map<String, dynamic>.from(message.data);
    await handleMessage(data);
  }

  bool _markHandledIfNew(RemoteMessage message) {
    final id = message.messageId?.trim();
    final key = (id != null && id.isNotEmpty)
        ? id
        : _fallbackDedupeKey(message.data);
    if (key == null) return true;

    if (_handledMessageIds.contains(key)) return false;
    _handledMessageIds.add(key);
    while (_handledMessageIds.length > _kMaxHandledIds) {
      _handledMessageIds.remove(_handledMessageIds.first);
    }
    return true;
  }

  String? _fallbackDedupeKey(Map<String, dynamic> data) {
    final sosId = data['sosId']?.toString() ?? data['sos_id']?.toString() ?? '';
    if (sosId.isEmpty) return null;
    return 'sos:$sosId';
  }

  /// Entry for parsed FCM `data` (after duplicate checks on [RemoteMessage]).
  Future<void> handleMessage(Map<String, dynamic> data) async {
    if (!isSosFcmDataMessage(data)) {
      if (kDebugMode) {
        debugPrint('[FCM][FG] skipped (not sos_request / invalid payload): $data');
      }
      return;
    }
    final payload = SosIncomingPayload.tryParse(data);
    if (payload == null) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      storePendingNotification(data);
      return;
    }

    if (!_canShowIncomingSos(payload.sosId)) {
      return;
    }

    // Always show the local notification (heads-up / lock screen / shade).
    await SosLocalNotifications.showSosAlert(payload, isBackground: false);

    // If the app is open, also push the full alert-incoming screen immediately
    // so the helper doesn't have to pull down the notification shade.
    _openAlertIncomingIfNeeded(payload);
  }

  /// Navigates to [AppRoutes.alertIncoming] when the app is open, unless:
  ///  • already on that screen for the same SOS
  ///  • already on the helper screen (accepted another SOS)
  void _openAlertIncomingIfNeeded(SosIncomingPayload payload) {
    if (FirebaseAuth.instance.currentUser == null) return;

    final currentRoute = Get.currentRoute;

    // Already viewing this exact incoming alert — do nothing.
    if (currentRoute == AppRoutes.alertIncoming) {
      final cur = Get.arguments;
      if (cur is Map && cur['sosId']?.toString() == payload.sosId) return;
    }

    // Busy responding to a different SOS as helper — do not interrupt.
    if (currentRoute == AppRoutes.sosHelper) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(AppRoutes.alertIncoming, arguments: payload.toRouteArguments());
    });
  }

  bool _canShowIncomingSos(String sosId) {
    if (!Get.isRegistered<AppStateService>()) return true;
    final app = Get.find<AppStateService>();
    final active = app.activeSos.value;
    if (active != null) {
      if (active.role == SosRole.sender) {
        return false;
      }
      if (active.id != sosId) {
        Get.snackbar(
          'SOS',
          'Finish your current emergency before responding to another.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return false;
      }
    }
    return true;
  }

  void storePendingNotification(Map<String, dynamic> data) {
    final payload = SosIncomingPayload.tryParse(data);
    if (payload == null) return;
    _pendingIncoming = _stringifyData(Map<String, dynamic>.from(data));
  }

  void processPendingNotification() {
    final pending = _pendingIncoming;
    _pendingIncoming = null;
    if (pending == null) return;
    final data = Map<String, dynamic>.from(pending);
    final payload = SosIncomingPayload.tryParse(data);
    if (payload == null) return;
    unawaited(SosLocalNotifications.showSosAlert(payload));
  }

  Map<String, String> _stringifyData(Map<String, dynamic> raw) {
    final out = <String, String>{};
    for (final e in raw.entries) {
      out[e.key] = e.value?.toString() ?? '';
    }
    return out;
  }
}
