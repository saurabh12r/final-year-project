import 'package:get/get.dart';

import '../bindings/alerts_bindings.dart';
import '../features/alerts/alert_detail_binding.dart';
import '../bindings/auth_bindings.dart';
import '../features/auth/login/login_binding.dart';
import '../features/auth/signup/signup_binding.dart';
import '../bindings/chat_binding.dart';
import '../bindings/dashboard_binding.dart';
import '../bindings/profile_binding.dart';
import '../bindings/settings_binding.dart';
import '../bindings/sos_bindings.dart';
import '../features/sos/helper/sos_helper_binding.dart';
import '../features/sos/incoming/alert_incoming_binding.dart';
import '../features/alerts/presentation/alert_detail/alert_detail_view.dart';
import '../features/alerts/presentation/alerts_list/alerts_list_view.dart';
import '../features/auth/login/presentation/login_view.dart';
import '../features/auth/otp/presentation/otp_view.dart';
import '../features/auth/signup/presentation/signup_view.dart';
import '../features/chat/presentation/chat_view.dart';
import '../features/dashboard/presentation/dashboard_view.dart';
import '../features/profile/presentation/profile_view.dart';
import '../features/settings/presentation/settings_view.dart';
import '../features/sos/helper/presentation/sos_helper_view.dart';
import '../features/sos/incoming/presentation/alert_incoming_view.dart';
import '../features/sos/sender/presentation/sos_sender_view.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final routes = <GetPage<dynamic>>[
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
      name: AppRoutes.otp,
      page: () => const OtpView(),
      binding: AuthBindings(),
    ),
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),
    GetPage(
      name: AppRoutes.sosSender,
      page: () => const SosSenderView(),
      binding: SosSenderBinding(),
    ),
    GetPage(
      name: AppRoutes.sosHelper,
      page: () => const SosHelperView(),
      binding: SosHelperBinding(),
    ),
    GetPage(
      name: AppRoutes.alertIncoming,
      page: () => const AlertIncomingView(),
      binding: AlertIncomingBinding(),
    ),
    GetPage(
      name: AppRoutes.chat,
      page: () => const ChatView(),
      binding: ChatBinding(),
    ),
    GetPage(
      name: AppRoutes.alerts,
      page: () => const AlertsListView(),
      binding: AlertsBindings(),
    ),
    GetPage(
      name: AppRoutes.alertDetail,
      page: () => const AlertDetailView(),
      binding: AlertDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      binding: ProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => const SettingsView(),
      binding: SettingsBinding(),
    ),
  ];
}

