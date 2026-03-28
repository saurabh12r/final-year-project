import 'package:get/get.dart';

import '../core/services/app_state_service.dart';
import '../features/alerts/alerts_controller.dart';

class AlertsBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AlertsController>(
      () => AlertsController(Get.find<AppStateService>()),
    );
  }
}
