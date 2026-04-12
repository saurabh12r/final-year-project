import 'package:cloud_firestore/cloud_firestore.dart';

/// Creates `users/{uid}` per `sos_firestore_schema.md` (collection `users`, field names as documented).
class UserFirestoreSetup {
  UserFirestoreSetup._();

  /// TODO: `emergencyContacts` is `[]` in the schema doc; element shape is not specified.
  /// We store the primary guardian as `{ name, phone }` per app signup fields.
  static Future<void> createUserDocument({
    required String uid,
    required String name,
    required String email,
    required String phoneE164,
    required String guardianName,
    required String guardianPhoneE164,
    required String fcmToken,
  }) async {
    final now = Timestamp.now();
    await FirebaseFirestore.instance.collection('users').doc(uid).set(<String, dynamic>{
      'name': name,
      'phone': phoneE164,
      'email': email,
      'fcmToken': fcmToken,
      'isAvailable': true,
      'activeSOSId': null,
      'location': <String, dynamic>{
        'lat': 0.0,
        'lng': 0.0,
        'geoPoint': const GeoPoint(0, 0),
        'updatedAt': now,
      },
      'emergencyContacts': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': guardianName,
          'phone': guardianPhoneE164,
        },
      ],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates `users/{uid}.fcmToken` (merge) — used on each login.
  static Future<void> updateFcmToken(String uid, String fcmToken) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set(
          <String, dynamic>{'fcmToken': fcmToken},
          SetOptions(merge: true),
        );
  }

  /// Updates `users/{uid}.location` exactly as defined in schema docs.
  static Future<void> updateUserLocation({
    required String uid,
    required double lat,
    required double lng,
  }) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set(
          <String, dynamic>{
            'location': <String, dynamic>{
              'lat': lat,
              'lng': lng,
              'geoPoint': GeoPoint(lat, lng),
              'updatedAt': FieldValue.serverTimestamp(),
            },
          },
          SetOptions(merge: true),
        );
  }
}
