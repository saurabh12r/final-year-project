import 'package:get/get.dart';

import '../core/services/app_state_service.dart';
import '../features/chat/chat_controller.dart';

class ChatBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ChatController>(() => ChatController(Get.find<AppStateService>()));
  }
}

