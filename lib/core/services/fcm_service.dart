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

const String _kSosRequestType = 'SOS_REQUEST';

/// Top-level handler (required for background isolate). Only initializes Firebase;
/// no background service or long-running work.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kDebugMode) {
    debugPrint('FCM background message: ${message.messageId} data=${message.data}');
  }
}

/// FCM for helper SOS flow: opens [AppRoutes.alertIncoming] with payload data.
class FcmService extends GetxService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Prevents duplicate handling of the same FCM (foreground + opened + retry).
  final Set<String> _handledMessageIds = <String>{};

  static const int _kMaxHandledIds = 200;

  Map<String, String>? _pendingIncoming;

  Future<void> init() async {
    try {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e, st) {
      debugPrint('FCM setForegroundNotificationPresentationOptions: $e\n$st');
    }

    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_onRemoteMessage(initial, showForegroundHint: false));
      });
    }

    FirebaseMessaging.onMessageOpenedApp.listen(
      (m) => unawaited(_onRemoteMessage(m, showForegroundHint: false)),
    );
    FirebaseMessaging.onMessage.listen(
      (m) => unawaited(_onRemoteMessage(m, showForegroundHint: true)),
    );
  }

  Future<void> _onRemoteMessage(
    RemoteMessage message, {
    required bool showForegroundHint,
  }) async {
    if (kDebugMode) {
      debugPrint(
        'FCM: id=${message.messageId} foregroundHint=$showForegroundHint data=${message.data}',
      );
    }

    if (!_markHandledIfNew(message)) return;

    final data = Map<String, dynamic>.from(message.data);
    await handleMessage(data, showForegroundHint: showForegroundHint);
  }

  /// Dedup by [RemoteMessage.messageId], with a fallback key from payload when id is missing.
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
    final sosId = data['sosId']?.toString() ?? '';
    if (sosId.isEmpty) return null;
    return 'sos:$sosId';
  }

  /// Single entry for parsed FCM `data` (after duplicate checks on [RemoteMessage]).
  ///
  /// Navigates to [AppRoutes.alertIncoming] when [type] is [SOS_REQUEST].
  Future<void> handleMessage(
    Map<String, dynamic> data, {
    bool showForegroundHint = false,
  }) async {
    final type = data['type']?.toString();
    if (type != _kSosRequestType) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      storePendingNotification(data);
      return;
    }

    await _navigateToIncoming(data, showForegroundHint: showForegroundHint);
  }

  /// Persists payload until [processPendingNotification] runs after login.
  void storePendingNotification(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    if (type != _kSosRequestType) return;
    _pendingIncoming = _stringifyData(data);
  }

  /// Call after successful login when [FirebaseAuth] has a user.
  void processPendingNotification() {
    final pending = _pendingIncoming;
    _pendingIncoming = null;
    if (pending == null) return;
    unawaited(_navigateToIncoming(Map<String, dynamic>.from(pending), showForegroundHint: false));
  }

  Map<String, String> _stringifyData(Map<String, dynamic> raw) {
    final out = <String, String>{};
    for (final e in raw.entries) {
      out[e.key] = e.value?.toString() ?? '';
    }
    return out;
  }

  Future<void> _navigateToIncoming(
    Map<String, dynamic> raw, {
    required bool showForegroundHint,
  }) async {
    final data = _stringifyData(raw);
    final sosId = data['sosId'] ?? '';
    if (sosId.isEmpty) return;

    if (!Get.isRegistered<AppStateService>()) return;
    final app = Get.find<AppStateService>();

    final active = app.activeSos.value;
    if (active != null) {
      if (active.role == SosRole.sender) {
        return;
      }
      if (active.id != sosId) {
        Get.snackbar(
          'SOS',
          'Finish your current emergency before responding to another.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
    }

    if (Get.currentRoute == AppRoutes.alertIncoming) {
      final args = Get.arguments;
      if (args is Map && args['sosId']?.toString() == sosId) {
        return;
      }
    }

    await Get.toNamed(AppRoutes.alertIncoming, arguments: data);

    if (showForegroundHint) {
      Get.snackbar('SOS', 'Incoming emergency request', snackPosition: SnackPosition.TOP);
    }
  }
}
