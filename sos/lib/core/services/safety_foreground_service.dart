import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import '../ble/ble_sos_foreground_task_handler.dart';
import 'safety_foreground_strings.dart';

/// Unified Android foreground service: BLE reconnect + notify, periodic location, stable process priority.
abstract final class SafetyForegroundService {
  static bool _initialized = false;

  static void ensureInitialized() {
    if (_initialized) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'guardian_safety_active',
        channelName: 'Safety monitoring',
        channelDescription: 'BLE, location, and SOS background protection.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        // Fires onRepeatEvent every 30 s — used to poll location in the
        // foreground-service isolate (getPositionStream is not usable there
        // because it requires Android Activity context).
        eventAction: ForegroundTaskEventAction.repeat(30000),
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
      ),
    );
    _initialized = true;
  }

  /// Call from logout paths so the task does not keep running after sign-out.
  static Future<void> stopOnLogout() async {
    if (kIsWeb) return;
    await stop();
  }

  /// Starts the foreground service (idempotent if already running).
  static Future<void> start() async {
    ensureInitialized();
    if (await FlutterForegroundTask.isRunningService) return;

    if (!kIsWeb) {
      final perm = await FlutterForegroundTask.checkNotificationPermission();
      if (perm != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }
    }

    final result = await FlutterForegroundTask.startService(
      serviceId: 501,
      serviceTypes: [
        ForegroundServiceTypes.location,
      ],
      notificationTitle: SafetyForegroundStrings.notificationTitle,
      notificationText: SafetyForegroundStrings.notificationBody,
      callback: safetyBleForegroundStartCallback,
    );

    switch (result) {
      case ServiceRequestSuccess():
        break;
      case ServiceRequestFailure(:final error):
        debugPrint('SafetyForegroundService.start failed: $error');
    }
  }

  /// Stops the foreground service if it is running.
  static Future<void> stop() async {
    if (!await FlutterForegroundTask.isRunningService) return;

    final result = await FlutterForegroundTask.stopService();
    switch (result) {
      case ServiceRequestSuccess():
        break;
      case ServiceRequestFailure(:final error):
        debugPrint('SafetyForegroundService.stop failed: $error');
    }
  }
}
