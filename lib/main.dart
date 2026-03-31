import 'dart:async' show unawaited;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';

import 'bindings/initial_binding.dart';
import 'firebase_options.dart';
import 'core/services/app_state_service.dart';
import 'core/services/auth_uid_cache.dart';
import 'core/services/fcm_service.dart' show FcmService, firebaseMessagingBackgroundHandler;
import 'core/services/location_service.dart';
import 'core/services/safety_foreground_service.dart';
import 'core/services/sos_alert_check.dart';
import 'core/services/sos_incoming_watcher.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterForegroundTask.initCommunicationPort();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final existingUser = FirebaseAuth.instance.currentUser;
  if (existingUser != null) {
    await AuthUidCache.setUid(existingUser.uid);
  }

  if (!Get.isRegistered<AppStateService>()) {
    Get.put<AppStateService>(AppStateService(), permanent: true);
  }
  if (FirebaseAuth.instance.currentUser != null) {
    Get.find<AppStateService>().isLoggedIn.value = true;
  }

  // Force portrait orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style (status bar)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.backgroundDark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const GuardianApp());
}

class GuardianApp extends StatefulWidget {
  const GuardianApp({super.key});

  @override
  State<GuardianApp> createState() => _GuardianAppState();
}

class _GuardianAppState extends State<GuardianApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SafetyForegroundService.ensureInitialized();
      // FcmService initializes itself automatically on Get.put via onInit()
      
      // If already logged in (app restart), kick off location + watcher immediately.
      final appState =
          Get.isRegistered<AppStateService>() ? Get.find<AppStateService>() : null;
      if (appState?.isLoggedIn.value == true) {
        _startTracking();
        _startIncomingWatcher();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final appState =
          Get.isRegistered<AppStateService>() ? Get.find<AppStateService>() : null;
      if (appState?.isLoggedIn.value == true) {
        unawaited(SosAlertCheck.run());
        // Re-attach the real-time watcher in case it dropped.
        _startIncomingWatcher();
      }
    }
  }

  static void _startTracking() {
    if (Get.isRegistered<LocationService>()) {
      unawaited(Get.find<LocationService>().startTracking());
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(SafetyForegroundService.start());
    }
  }

  static void _startIncomingWatcher() {
    if (Get.isRegistered<SosIncomingWatcher>()) {
      Get.find<SosIncomingWatcher>().startWatching();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Get.isRegistered<AppStateService>() ? Get.find<AppStateService>() : null;
    final initialRoute = (appState?.isLoggedIn.value ?? false) ? AppRoutes.dashboard : AppRoutes.login;

    return GetMaterialApp(
      title: 'Guardian — Women Safety SOS',
      debugShowCheckedModeBanner: false,

      // Theme
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,

      // Initial bindings
      initialBinding: InitialBinding(),

      // Navigation
      initialRoute: initialRoute,
      getPages: AppPages.routes,

      // Default transition
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
