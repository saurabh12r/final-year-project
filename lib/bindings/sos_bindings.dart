import 'package:get/get.dart';

import '../core/services/app_state_service.dart';
import '../features/sos/sender/sos_sender_controller.dart';

class SosSenderBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SosSenderController>(
      () => SosSenderController(Get.find<AppStateService>()),
    );
  }
}

