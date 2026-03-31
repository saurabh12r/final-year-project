import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'ble_sos_foreground_ble.dart';
import 'ble_sos_foreground_location.dart';

/// Foreground-task entry point (separate isolate).
@pragma('vm:entry-point')
void safetyBleForegroundStartCallback() {
  FlutterForegroundTask.setTaskHandler(_SafetyForegroundTaskHandler());
}

final class _SafetyForegroundTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    // Start location FIRST and in isolation — it must never be blocked by BLE.
    try {
      await BleSosForegroundLocation.instance.start();
    } catch (e) {
      debugPrint('[FG] Location start error: $e');
    }
    // BLE is best-effort — failures here must not affect location.
    try {
      await BleSosForegroundBle.instance.start();
    } catch (e) {
      debugPrint('[FG] BLE start error: $e');
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Tick fires every 30 s (configured in SafetyForegroundService).
    // We use one-shot getCurrentPosition() here because getPositionStream()
    // requires Android Activity context which is unavailable in this isolate.
    unawaited(BleSosForegroundLocation.instance.updateNow());
  }

  /// Receives messages from the main isolate via
  /// [FlutterForegroundTask.sendDataToTask].
  ///
  /// Supported messages:
  ///   `{'ble_connect': '<deviceId>'}` — connect to a specific device now.
  ///   `{'ble_disconnect': true}`      — disconnect and stop reconnecting.
  ///   `{'ble_enabled': false}`        — disable BLE entirely.
  ///   `{'ble_enabled': true}`         — re-enable BLE (reads saved device).
  @override
  Future<void> onReceiveData(Object data) async {
    if (data is! Map) return;

    final connectId = data['ble_connect'];
    if (connectId is String && connectId.isNotEmpty) {
      await BleSosForegroundBle.instance.connectTo(connectId);
      return;
    }

    if (data['ble_disconnect'] == true) {
      await BleSosForegroundBle.instance.disconnectAll();
      return;
    }

    final enabled = data['ble_enabled'];
    if (enabled == false) {
      await BleSosForegroundBle.instance.stop();
    } else if (enabled == true) {
      await BleSosForegroundBle.instance.start();
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    try {
      await BleSosForegroundLocation.instance.stop();
    } catch (_) {}
    try {
      await BleSosForegroundBle.instance.stop();
    } catch (_) {}
  }
}
