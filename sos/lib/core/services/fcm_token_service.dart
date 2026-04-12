import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Resolves the device FCM registration token for `users.fcmToken` in Firestore.
class FcmTokenService {
  FcmTokenService._();

  /// Returns `null` if messaging is unavailable, permission denied, or token fetch fails.
  static Future<String?> getToken() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM: notification permission denied');
      }
      return await messaging.getToken();
    } catch (e, st) {
      debugPrint('FCM getToken failed: $e\n$st');
      return null;
    }
  }
}
