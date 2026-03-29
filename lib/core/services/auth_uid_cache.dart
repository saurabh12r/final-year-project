import 'package:shared_preferences/shared_preferences.dart';

/// Persists Firebase Auth uid for isolates that cannot rely on [FirebaseAuth.instance]
/// (e.g. foreground task). Keep in sync with login/logout.
abstract final class AuthUidCache {
  static const String _key = 'cached_firebase_uid';

  static Future<void> setUid(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    if (uid == null || uid.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, uid);
    }
  }

  static Future<String?> getUid() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_key);
    if (v == null || v.isEmpty) return null;
    return v;
  }
}
