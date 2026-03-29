/// Shared copy for the Android foreground notification (avoid import cycles with BLE task).
abstract final class SafetyForegroundStrings {
  static const String notificationTitle = 'Safety Active';
  static const String notificationBody = 'Running SOS protection in background';
}
