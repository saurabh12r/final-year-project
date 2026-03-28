import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../core/services/app_state_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/sos_service.dart';
import '../../routes/app_routes.dart';

class SettingsController extends GetxController {
  final notificationsEnabled = true.obs;
  final locationSharingEnabled = true.obs;

  Future<void> logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    if (Get.isRegistered<AppStateService>()) {
      Get.find<AppStateService>().isLoggedIn.value = false;
      Get.find<AppStateService>().activeSos.value = null;
    }
    if (Get.isRegistered<LocationService>()) {
      await Get.find<LocationService>().stopTracking();
    }
    if (Get.isRegistered<SosService>()) {
      Get.find<SosService>().stopHelperAssignmentWatch();
    }
    Get.offAllNamed(AppRoutes.login);
  }
}
