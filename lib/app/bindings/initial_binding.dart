import 'package:get/get.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // Register global/app-level services here as lazy singletons.
    // Example (add when services are created):
    // Get.lazyPut<AuthService>(() => AuthService(), fenix: true);
    // Get.lazyPut<StorageService>(() => StorageService(), fenix: true);
  }
}
