import 'package:get/get.dart';

enum SosRole { sender, helper }

class ActiveSos {
  ActiveSos({
    required this.id,
    required this.role,
    this.isCompleted = false,
  });

  final String id;
  final SosRole role;
  final bool isCompleted;

  ActiveSos copyWith({bool? isCompleted}) => ActiveSos(
        id: id,
        role: role,
        isCompleted: isCompleted ?? this.isCompleted,
      );
}

class AppStateService extends GetxService {
  final Rxn<ActiveSos> activeSos = Rxn<ActiveSos>();
  final isLoggedIn = false.obs;
}

