import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';
import '../../routes/app_routes.dart';
import 'sos_action_handler.dart' show SosActionResult, SosPostAction, handleSOSAction;
import 'sos_incoming_payload.dart';

const String _kAndroidChannelId = 'sos_incoming_alerts_v2';
const String _kIosCategoryId = 'sos_incoming_actions';

const String _kActionAccept = 'ACCEPT';
const String _kActionDecline = 'DECLINE';

// SharedPreferences key — stores sosId of an accepted SOS that still needs navigation.
const String _kPendingHelperSosId = 'sos_pending_helper_nav';

final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

bool _initialized = false;

/// Local SOS alert with ACCEPT / DECLINE — uses [SosActionHandler.handleSOSAction] only.
class SosLocalNotifications {
  SosLocalNotifications._();

  static Future<void> init({bool isBackground = false}) async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    final iosCategories = <DarwinNotificationCategory>[
      DarwinNotificationCategory(
        _kIosCategoryId,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            _kActionAccept,
            'Accept',
            options: {DarwinNotificationActionOption.foreground},
          ),
          DarwinNotificationAction.plain(
            _kActionDecline,
            'Decline',
            options: {DarwinNotificationActionOption.destructive},
          ),
        ],
        options: {DarwinNotificationCategoryOption.allowInCarPlay},
      ),
    ];
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      notificationCategories: iosCategories,
    );

    await _plugin.initialize(
      settings: InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: sosNotificationBackgroundAction,
    );

    await _ensureAndroidChannel();

    if (!isBackground) {
      await _requestAndroidPostPermissionIfNeeded();

      // Check if app was cold-started from a notification tap or action.
      try {
        final launchDetails = await _plugin.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp ?? false) {
          final r = launchDetails!.notificationResponse;
          if (r != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _onNotificationResponse(r);
            });
          }
        }
      } catch (e) {
        debugPrint('getNotificationAppLaunchDetails error: $e');
      }

      // Fallback: if a background ACCEPT wrote a pending nav (e.g. older Android quirks),
      // pick it up and navigate to the helper screen.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _consumePendingHelperNav();
      });
    }

    _initialized = true;
  }

  static Future<void> _ensureAndroidChannel() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _kAndroidChannelId,
        'SOS Emergency Alerts',
        description: 'Incoming emergency SOS requests — requires immediate attention',
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
        showBadge: true,
      ),
    );
  }

  static Future<void> _requestAndroidPostPermissionIfNeeded() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestFullScreenIntentPermission();
    } catch (e) {
      debugPrint('Skipped/Failed permission request: $e');
    }
  }

  /// Show SOS alert with ACCEPT / DECLINE buttons and full SOS details.
  static Future<void> showSosAlert(SosIncomingPayload payload, {bool isBackground = false}) async {
    await init(isBackground: isBackground);

    final name = payload.senderName?.trim().isNotEmpty == true
        ? payload.senderName!.trim()
        : 'Someone';
    final locationLine = _formatLocation(payload.lat, payload.lng);

    const title = '🚨 Emergency SOS Alert';
    final shortBody = '$name needs immediate help!';
    final expandedBody =
        '$name has triggered an emergency and needs help right now!\n\n'
        '📍 $locationLine\n\n'
        'Tap ACCEPT to respond or DECLINE to skip.';

    final actions = <AndroidNotificationAction>[
      const AndroidNotificationAction(
        _kActionAccept,
        '✅  ACCEPT',
        // showsUserInterface: true → app is brought to foreground and
        // onDidReceiveNotificationResponse fires in the main isolate.
        showsUserInterface: true,
        cancelNotification: true,
      ),
      const AndroidNotificationAction(
        _kActionDecline,
        '❌  DECLINE',
        // showsUserInterface: false → background isolate handles it silently.
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ];

    final androidDetails = AndroidNotificationDetails(
      _kAndroidChannelId,
      'SOS Emergency Alerts',
      channelDescription: 'Incoming emergency SOS requests',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      color: Colors.red,
      ledColor: Colors.red,
      ledOnMs: 500,
      ledOffMs: 500,
      actions: actions,
      styleInformation: BigTextStyleInformation(
        expandedBody,
        contentTitle: title,
        summaryText: shortBody,
        htmlFormatBigText: false,
        htmlFormatContentTitle: false,
        htmlFormatSummaryText: false,
      ),
    );

    final iosDetails = DarwinNotificationDetails(
      categoryIdentifier: _kIosCategoryId,
      subtitle: locationLine,
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);
    final id = payload.sosId.hashCode & 0x7fffffff;

    await _plugin.show(
      id: id,
      title: title,
      body: shortBody,
      notificationDetails: details,
      payload: payload.toPayloadJson(),
    );
  }

  static String _formatLocation(double? lat, double? lng) {
    if (lat == null || lng == null) return 'Location unavailable';
    final latLabel = lat >= 0
        ? '${lat.toStringAsFixed(5)}° N'
        : '${lat.abs().toStringAsFixed(5)}° S';
    final lngLabel = lng >= 0
        ? '${lng.toStringAsFixed(5)}° E'
        : '${lng.abs().toStringAsFixed(5)}° W';
    return '$latLabel, $lngLabel';
  }

  static void _onNotificationResponse(NotificationResponse response) {
    unawaited(_dispatchNotificationResponse(response, isBackgroundIsolate: false));
  }

  /// Checks SharedPreferences for a pending helper-page navigation that was stored
  /// by the background isolate (ACCEPT action on older devices / edge cases).
  static Future<void> _consumePendingHelperNav() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sosId = prefs.getString(_kPendingHelperSosId);
      if (sosId == null || sosId.isEmpty) return;
      await prefs.remove(_kPendingHelperSosId);

      if (FirebaseAuth.instance.currentUser == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.offAllNamed(
          AppRoutes.sosHelper,
          arguments: <String, dynamic>{'sosId': sosId},
        );
      });
    } catch (e) {
      debugPrint('SOS pending nav consume error: $e');
    }
  }
}

/// Top-level for background isolate — handles DECLINE and edge-case ACCEPT fallback.
@pragma('vm:entry-point')
void sosNotificationBackgroundAction(NotificationResponse response) {
  unawaited(_dispatchNotificationResponse(response, isBackgroundIsolate: true));
}

Future<void> _dispatchNotificationResponse(
  NotificationResponse response, {
  required bool isBackgroundIsolate,
}) async {
  try {
    if (isBackgroundIsolate) {
      WidgetsFlutterBinding.ensureInitialized();
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
    }

    final payload = SosIncomingPayload.fromPayloadJson(response.payload);
    if (payload == null) {
      debugPrint('SOS notification: missing payload');
      return;
    }

    // Explicitly remove the notification from the system tray
    final id = payload.sosId.hashCode & 0x7fffffff;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}

    final actionId = response.actionId?.trim();

    // Body tap — open the incoming alert screen (foreground only).
    if (actionId == null || actionId.isEmpty) {
      if (!isBackgroundIsolate) {
        await _openIncomingScreen(payload);
      }
      return;
    }

    final result = await handleSOSAction(action: actionId, payload: payload);

    if (isBackgroundIsolate) {
      // Background isolate can't navigate — persist pending nav so the main
      // isolate picks it up when the app resumes.
      if (result.success && result.postAction == SosPostAction.navigateHelper) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kPendingHelperSosId, payload.sosId);
        } catch (_) {}
      }
      return;
    }

    await _applyResultUi(result, payload);
  } catch (e, st) {
    debugPrint('SOS notification dispatch error: $e\n$st');
  }
}

Future<void> _openIncomingScreen(SosIncomingPayload payload) async {
  if (FirebaseAuth.instance.currentUser == null) return;

  final args = payload.toRouteArguments();
  final sosId = args['sosId']?.toString() ?? '';
  if (sosId.isEmpty) return;

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (Get.currentRoute == AppRoutes.alertIncoming) {
      final cur = Get.arguments;
      if (cur is Map && cur['sosId']?.toString() == sosId) return;
    }
    try {
      await Get.toNamed(AppRoutes.alertIncoming, arguments: args);
    } catch (e, st) {
      debugPrint('SOS open incoming: $e\n$st');
    }
  });
}

Future<void> _applyResultUi(SosActionResult result, SosIncomingPayload payload) async {
  if (!result.success) {
    Get.snackbar('SOS', result.errorMessage ?? 'Something went wrong');
    return;
  }

  switch (result.postAction) {
    case SosPostAction.navigateHelper:
      await Get.offAllNamed(
        AppRoutes.sosHelper,
        arguments: <String, dynamic>{'sosId': payload.sosId},
      );
      break;
    case SosPostAction.popIncoming:
      final ctx = Get.context;
      if (ctx != null && Navigator.of(ctx).canPop()) {
        Get.back<void>();
      } else {
        await Get.offAllNamed(AppRoutes.dashboard);
      }
      break;
    case SosPostAction.none:
      break;
  }
}
