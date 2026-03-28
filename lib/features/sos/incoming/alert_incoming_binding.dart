import 'package:get/get.dart';

import '../../../core/services/app_state_service.dart';
import 'alert_incoming_controller.dart';

class AlertIncomingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AlertIncomingController>(
      () => AlertIncomingController(Get.find<AppStateService>()),
      fenix: true,
    );
  }
}
