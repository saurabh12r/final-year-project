import 'package:get/get.dart';

import '../core/services/app_state_service.dart';
import '../features/dashboard/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DashboardController>(
      () => DashboardController(Get.find<AppStateService>()),
    );
  }
}
