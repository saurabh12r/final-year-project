import 'dart:async' show unawaited;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'bindings/initial_binding.dart';
import 'firebase_options.dart';
import 'core/services/app_state_service.dart';
import 'core/services/fcm_service.dart' show FcmService, firebaseMessagingBackgroundHandler;
import 'core/theme/app_theme.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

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

class _GuardianAppState extends State<GuardianApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<FcmService>()) {
        unawaited(Get.find<FcmService>().init());
      }
    });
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
