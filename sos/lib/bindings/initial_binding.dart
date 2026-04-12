import 'package:get/get.dart';

import '../core/services/app_state_service.dart';
import '../core/services/ble_connection_service.dart';
import '../core/services/fcm_service.dart';
import '../core/services/location_service.dart';
import '../core/services/sos_incoming_watcher.dart';
import '../core/services/sos_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AppStateService>()) {
      Get.put<AppStateService>(AppStateService(), permanent: true);
    }
    if (!Get.isRegistered<LocationService>()) {
      Get.put<LocationService>(LocationService(), permanent: true);
    }
    if (!Get.isRegistered<SosService>()) {
      Get.put<SosService>(SosService(), permanent: true);
    }
    if (!Get.isRegistered<FcmService>()) {
      Get.put<FcmService>(FcmService(), permanent: true);
    }
    if (!Get.isRegistered<BleConnectionService>()) {
      Get.put<BleConnectionService>(BleConnectionService(), permanent: true);
    }
    if (!Get.isRegistered<SosIncomingWatcher>()) {
      Get.put<SosIncomingWatcher>(SosIncomingWatcher(), permanent: true);
    }
  }
}

