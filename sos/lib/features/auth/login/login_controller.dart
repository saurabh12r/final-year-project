import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/services/app_state_service.dart';
import '../../../core/services/auth_uid_cache.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/fcm_token_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/sos_incoming_watcher.dart';
import '../user_firestore_setup.dart';
import '../../../routes/app_routes.dart';

class LoginController extends GetxController {
  /// Default: India (+91). User can pick any country from the picker.
  static const String defaultCountryIso = 'IN';

  /// Lazy access so widget tests can build the login screen without Firebase native init.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String phoneNumber = '';
  final RxBool isLoading = false.obs;
  String verificationId = '';

  /// Selected dial country (starts at +91 / India).
  final Rx<CountryCode> selectedCountry = CountryCode.fromCountryCode(defaultCountryIso).obs;

  @override
  void onInit() {
    super.onInit();
    // Logout flow: stop tracking while on the login screen.
    if (Get.isRegistered<LocationService>()) {
      unawaited(Get.find<LocationService>().stopTracking());
    }
  }

  @override
  void onReady() {
    super.onReady();
    // Firebase session still valid → skip login (e.g. edge navigation to this route).
    if (_auth.currentUser != null) {
      unawaited(AuthUidCache.setUid(_auth.currentUser!.uid));
      Get.find<AppStateService>().isLoggedIn.value = true;
      Get.offAllNamed(AppRoutes.dashboard);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<FcmService>()) {
          Get.find<FcmService>().processPendingNotification();
        }
      });
      return;
    }
    Get.find<AppStateService>().isLoggedIn.value = false;
  }

  void onCountryChanged(CountryCode code) {
    selectedCountry.value = code;
  }

  /// E.164-style string for Firebase: [dialCode][national digits].
  String get e164Phone {
    final dial = selectedCountry.value.dialCode ?? '';
    return '$dial$phoneNumber';
  }

  int get _e164DigitCount {
    final dialDigits = (selectedCountry.value.dialCode ?? '').replaceAll(RegExp(r'\D'), '');
    return dialDigits.length + phoneNumber.length;
  }

  void onPhoneChanged(String value) {
    phoneNumber = value.replaceAll(RegExp(r'\D'), '');
  }

  /// `users.phone` must equal [e164] (see `sos_firestore_schema.md`).
  /// Requires Firestore rules (or a callable) that allow this query before sign-in.
  Future<bool> _registeredUserExists(String e164) async {
    final snap = await _firestore
        .collection('users')
        .where('phone', isEqualTo: e164)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  void onContinuePressed() async {
    if (phoneNumber.isEmpty || _e164DigitCount < 8 || _e164DigitCount > 15) {
      Get.snackbar('Error', 'Enter valid phone number');
      return;
    }

    final phone = e164Phone;

    isLoading.value = true;
    try {
      final exists = await _registeredUserExists(phone);
      if (!exists) {
        isLoading.value = false;
        Get.snackbar('Account', 'No account for this number. Create one to continue.');
        Get.toNamed(AppRoutes.signup, arguments: {'phone': phone});
        return;
      }
    } catch (e, st) {
      debugPrint('Login user lookup failed: $e\n$st');
      isLoading.value = false;
      Get.snackbar('Error', 'Could not verify account. Check connection and try again.');
      return;
    }

    await sendOtp(phone);
  }

  Future<void> sendOtp(String phone) async {
    isLoading.value = true;

    await _auth.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
        await onLoginSuccess();
      },
      verificationFailed: (FirebaseAuthException e) {
        Get.snackbar('Error', e.message ?? 'Verification failed');
        isLoading.value = false;
      },
      codeSent: (String verId, int? resendToken) {
        verificationId = verId;

        Get.toNamed(AppRoutes.otp, arguments: {
          'phone': phone,
          'verificationId': verId,
        });

        isLoading.value = false;
      },
      codeAutoRetrievalTimeout: (String verId) {
        verificationId = verId;
        isLoading.value = false;
      },
    );
  }

  Future<void> onLoginSuccess() async {
    isLoading.value = false;
    final user = _auth.currentUser;
    if (user != null) {
      await AuthUidCache.setUid(user.uid);
      try {
        final token = await FcmTokenService.getToken() ?? '';
        await UserFirestoreSetup.updateFcmToken(user.uid, token);
      } catch (e, st) {
        debugPrint('FCM token update on login failed: $e\n$st');
      }
    }
    if (Get.isRegistered<LocationService>()) {
      unawaited(Get.find<LocationService>().startTracking());
    }
    Get.find<AppStateService>().isLoggedIn.value = true;
    // Start real-time watcher so incoming SOS alerts appear immediately.
    if (Get.isRegistered<SosIncomingWatcher>()) {
      Get.find<SosIncomingWatcher>().startWatching();
    }
    Get.offAllNamed(AppRoutes.dashboard);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<FcmService>()) {
        Get.find<FcmService>().processPendingNotification();
      }
    });
  }

  void toSignup() => Get.toNamed(AppRoutes.signup);
}
