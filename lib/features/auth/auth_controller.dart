import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform, debugPrint;
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/services/app_state_service.dart';
import '../../core/services/auth_uid_cache.dart';
import '../../core/services/fcm_service.dart';
import '../../core/services/fcm_token_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/safety_foreground_service.dart';
import '../../routes/app_routes.dart';
import 'user_firestore_setup.dart';

class AuthController extends GetxController {
  final AppStateService _appState = Get.find<AppStateService>();

  final email = ''.obs;
  final password = ''.obs;
  final name = ''.obs;
  final phone = ''.obs;

  final isLoading = false.obs;

  final otpDigits = List.generate(6, (_) => ''.obs);
  final otpFocusNodes = List.generate(6, (_) => FocusNode());

  /// E.164 from login OTP flow (e.g. +91xxxxxxxxxx). Empty for signup mock flow.
  String phoneE164 = '';

  /// Firebase Phone Auth verification id from login; empty for signup mock flow.
  String verificationId = '';

  String get phoneDisplay => phoneE164.isNotEmpty ? phoneE164 : '+91 1234567890';

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final p = args['phone'];
      final v = args['verificationId'];
      if (p is String) phoneE164 = p;
      if (v is String) verificationId = v;
    }
  }

  @override
  void onClose() {
    for (final n in otpFocusNodes) {
      n.dispose();
    }
    super.onClose();
  }

  void toSignup() => Get.toNamed(AppRoutes.signup);
  void toLogin() => Get.offAllNamed(AppRoutes.login);

  Future<void> submitLogin() async {
    isLoading.value = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    isLoading.value = false;
    Get.toNamed(AppRoutes.otp);
  }

  Future<void> submitOtp() async {
    if (verificationId.isEmpty) {
      isLoading.value = true;
      await Future<void>.delayed(const Duration(milliseconds: 350));
      isLoading.value = false;
      _startTracking();
      _appState.isLoggedIn.value = true;
      Get.offAllNamed(AppRoutes.dashboard);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<FcmService>()) {
          Get.find<FcmService>().processPendingNotification();
        }
      });
      return;
    }

    final code = otpDigits.map((e) => e.value).join();
    if (code.length != 6) {
      Get.snackbar('Error', 'Enter the 6-digit code');
      return;
    }

    isLoading.value = true;
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: code,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        Get.snackbar('Error', 'Sign-in failed');
        return;
      }

      await AuthUidCache.setUid(user.uid);

      final fcmToken = await FcmTokenService.getToken() ?? '';

      final raw = Get.arguments;
      if (raw is Map && raw['signupProfile'] is Map) {
        final p = Map<String, dynamic>.from(raw['signupProfile']! as Map);
        try {
          await UserFirestoreSetup.createUserDocument(
            uid: user.uid,
            name: p['name']! as String,
            email: p['email']! as String,
            phoneE164: phoneE164.isNotEmpty ? phoneE164 : (raw['phone'] as String? ?? ''),
            guardianName: p['guardianName']! as String,
            guardianPhoneE164: p['guardianPhoneE164']! as String,
            fcmToken: fcmToken,
          );
        } catch (e, st) {
          debugPrint('OTP signup Firestore failed: $e\n$st');
          Get.snackbar('Error', 'Could not save your profile. Try again.');
          await AuthUidCache.setUid(null);
          await FirebaseAuth.instance.signOut();
          return;
        }
      } else {
        try {
          await UserFirestoreSetup.updateFcmToken(user.uid, fcmToken);
        } catch (e, st) {
          debugPrint('FCM token update on login failed: $e\n$st');
        }
      }

      _startTracking();
      _appState.isLoggedIn.value = true;
      Get.offAllNamed(AppRoutes.dashboard);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<FcmService>()) {
          Get.find<FcmService>().processPendingNotification();
        }
      });
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Error', e.message ?? 'Verification failed');
    } finally {
      isLoading.value = false;
    }
  }

  void setOtpDigit(int index, String value) {
    final v = value.trim();
    otpDigits[index].value = v.isEmpty ? '' : v.characters.last;
  }

  void _startTracking() {
    if (Get.isRegistered<LocationService>()) {
      unawaited(Get.find<LocationService>().startTracking());
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      SafetyForegroundService.ensureInitialized();
      unawaited(SafetyForegroundService.start());
    }
  }
}
