import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/services/app_state_service.dart';
import '../../../core/services/auth_uid_cache.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/fcm_token_service.dart';
import '../../../core/services/location_service.dart';
import '../../../routes/app_routes.dart';
import '../user_firestore_setup.dart';

/// Signup uses **Firebase Phone Auth** (no password field in UI). After OTP verification,
/// [AuthController] writes Firestore; auto-verification is handled here.
class SignupController extends GetxController {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  final name = ''.obs;
  final email = ''.obs;
  final phone = ''.obs;
  final guardianName = ''.obs;
  final guardianPhone = ''.obs;

  final isLoading = false.obs;

  static final _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

  static const String _defaultCountryCode = '91';

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final p = args['phone'];
      if (p is String) {
        final digits = p.replaceAll(RegExp(r'\D'), '');
        if (digits.length >= 10) {
          phone.value = digits.substring(digits.length - 10);
        }
      }
    }
  }

  String get _phoneE164 => '+$_defaultCountryCode${_digitsOnly(phone.value, 10)}';

  String get _guardianPhoneE164 => '+$_defaultCountryCode${_digitsOnly(guardianPhone.value, 10)}';

  String _digitsOnly(String raw, int expectedLen) {
    final d = raw.replaceAll(RegExp(r'\D'), '');
    return d.length >= expectedLen ? d.substring(d.length - expectedLen) : d;
  }

  bool _validate() {
    if (name.value.trim().isEmpty) {
      Get.snackbar('Error', 'Name is required');
      return false;
    }
    if (!_emailRegex.hasMatch(email.value.trim())) {
      Get.snackbar('Error', 'Enter a valid email address');
      return false;
    }
    final d = _digitsOnly(phone.value, 10);
    if (d.length != 10) {
      Get.snackbar('Error', 'Phone must be 10 digits');
      return false;
    }
    if (guardianName.value.trim().isEmpty) {
      Get.snackbar('Error', 'Guardian name is required');
      return false;
    }
    final gd = _digitsOnly(guardianPhone.value, 10);
    if (gd.length != 10) {
      Get.snackbar('Error', 'Guardian contact must be 10 digits');
      return false;
    }
    return true;
  }

  /// Called after Firebase signs in the user (instant verification on some devices).
  Future<void> _completeSignupAfterSignIn(User user) async {
    try {
      final fcmToken = await FcmTokenService.getToken() ?? '';
      await UserFirestoreSetup.createUserDocument(
        uid: user.uid,
        name: name.value.trim(),
        email: email.value.trim(),
        phoneE164: _phoneE164,
        guardianName: guardianName.value.trim(),
        guardianPhoneE164: _guardianPhoneE164,
        fcmToken: fcmToken,
      );
      await AuthUidCache.setUid(user.uid);
      if (Get.isRegistered<LocationService>()) {
        await Get.find<LocationService>().startTracking();
      }
      Get.find<AppStateService>().isLoggedIn.value = true;
      Get.offAllNamed(AppRoutes.dashboard);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<FcmService>()) {
          Get.find<FcmService>().processPendingNotification();
        }
      });
    } catch (e, st) {
      debugPrint('Signup Firestore write failed: $e\n$st');
      Get.snackbar('Error', 'Could not save your profile. Try again.');
      await AuthUidCache.setUid(null);
      await _auth.signOut();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> onSignupPressed() async {
    if (!_validate()) return;

    isLoading.value = true;

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: _phoneE164,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            await _auth.signInWithCredential(credential);
            final user = _auth.currentUser;
            if (user != null) {
              await _completeSignupAfterSignIn(user);
            }
          } on FirebaseAuthException catch (e) {
            Get.snackbar('Error', e.message ?? 'Sign-in failed');
            isLoading.value = false;
          }
        },
      verificationFailed: (FirebaseAuthException e) {
        Get.snackbar('Error', e.message ?? 'Verification failed');
        isLoading.value = false;
      },
      codeSent: (String verId, int? resendToken) {
        Get.toNamed(
          AppRoutes.otp,
          arguments: <String, dynamic>{
            'phone': _phoneE164,
            'verificationId': verId,
            'signupProfile': <String, dynamic>{
              'name': name.value.trim(),
              'email': email.value.trim(),
              'guardianName': guardianName.value.trim(),
              'guardianPhoneE164': _guardianPhoneE164,
            },
          },
        );
        isLoading.value = false;
      },
      codeAutoRetrievalTimeout: (String verId) {
        isLoading.value = false;
      },
    );
    } catch (e, st) {
      debugPrint('verifyPhoneNumber failed: $e\n$st');
      Get.snackbar('Error', 'Could not start phone verification');
      isLoading.value = false;
    }
  }
}
