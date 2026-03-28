import 'package:get/get.dart';

import '../pages/splash/splash_view.dart';
import '../pages/splash/splash_binding.dart';
import '../pages/onboarding/onboarding_view.dart';
import '../pages/onboarding/onboarding_binding.dart';
import '../pages/auth/login/login_view.dart';
import '../pages/auth/login/login_binding.dart';
import '../pages/auth/signup/signup_view.dart';
import '../pages/auth/signup/signup_binding.dart';
import '../pages/auth/otp/otp_view.dart';
import '../pages/auth/otp/otp_binding.dart';
import '../pages/home/home_view.dart';
import '../pages/home/home_binding.dart';
import '../pages/sos/sos_active_view.dart';
import '../pages/sos/sos_binding.dart';
import '../pages/contacts/contacts_view.dart';
import '../pages/contacts/contacts_binding.dart';
import '../pages/contacts/add_contact_view.dart';
import '../pages/tracking/live_tracking_view.dart';
import '../pages/tracking/tracking_binding.dart';
import '../pages/profile/profile_view.dart';
import '../pages/profile/profile_binding.dart';
import '../pages/settings/settings_view.dart';
import '../pages/settings/settings_binding.dart';
import '../pages/history/alert_history_view.dart';
import '../pages/history/history_binding.dart';

import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final routes = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingView(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: LoginBinding(),
    ),
    GetPage(
      name: AppRoutes.signup,
      page: () => const SignupView(),
      binding: SignupBinding(),
    ),
    GetPage(
      name: AppRoutes.otpVerification,
      page: () => const OtpView(),
      binding: OtpBinding(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.sosActive,
      page: () => const SosActiveView(),
      binding: SosBinding(),
    ),
    GetPage(
      name: AppRoutes.contacts,
      page: () => const ContactsView(),
      binding: ContactsBinding(),
    ),
    GetPage(
      name: AppRoutes.addContact,
      page: () => const AddContactView(),
    ),
    GetPage(
      name: AppRoutes.liveTracking,
      page: () => const LiveTrackingView(),
      binding: TrackingBinding(),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: AppRoutes.alertHistory,
      page: () => const AlertHistoryView(),
      binding: HistoryBinding(),
    ),
  ];
}
