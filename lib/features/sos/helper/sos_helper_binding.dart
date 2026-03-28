import 'package:get/get.dart';

import 'sos_helper_controller.dart';

class SosHelperBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SosHelperController>(() => SosHelperController(), fenix: true);
  }
}
