import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'ble_sos_foreground_location.dart';

/// Foreground-task entry point (separate isolate).
@pragma('vm:entry-point')
void safetyBleForegroundStartCallback() {
  FlutterForegroundTask.setTaskHandler(_SafetyForegroundTaskHandler());
}

final class _SafetyForegroundTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await BleSosForegroundLocation.instance.start();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await BleSosForegroundLocation.instance.stop();
  }
}
