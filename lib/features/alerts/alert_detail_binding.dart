import 'package:get/get.dart';

import 'alert_detail_controller.dart';

class AlertDetailBinding extends Bindings {
  @override
  void dependencies() {
    // Recreate after pop so each navigation gets fresh [Get.arguments] / sosId.
    Get.lazyPut<AlertDetailController>(() => AlertDetailController(), fenix: true);
  }
}
