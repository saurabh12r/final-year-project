import 'dart:async' show StreamSubscription, unawaited;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';

import '../../core/services/app_state_service.dart';
import '../../core/services/auth_uid_cache.dart';
import '../../core/services/location_service.dart';
import '../../core/services/safety_foreground_service.dart';
import '../../core/services/sos_service.dart';
import '../../routes/app_routes.dart';

/// Profile: `users/{uid}` per `sos_firestore_schema.md`.
class ProfileController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Rxn<Map<String, dynamic>> userData = Rxn<Map<String, dynamic>>();
  final RxBool isLoading = true.obs;
  final RxBool isSavingContacts = false.obs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;

  @override
  void onInit() {
    super.onInit();
    listenUser();
  }

  @override
  void onClose() {
    final sub = _userSub;
    _userSub = null;
    if (sub != null) unawaited(sub.cancel());
    super.onClose();
  }

  void listenUser() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      isLoading.value = false;
      userData.value = null;
      return;
    }

    isLoading.value = true;
    _userSub?.cancel();
    _userSub = _firestore.collection('users').doc(uid).snapshots().listen(
      (doc) {
        isLoading.value = false;
        if (!doc.exists || doc.data() == null) {
          userData.value = null;
          return;
        }
        userData.value = doc.data();
      },
      onError: (Object e, StackTrace st) {
        debugPrint('Profile users/$uid listen error: $e\n$st');
        isLoading.value = false;
        userData.value = null;
      },
    );
  }

  /// Display name for header (never null for UI).
  String get displayName {
    final n = userData.value?['name'];
    if (n is String && n.trim().isNotEmpty) return n.trim();
    return '—';
  }

  String get displayPhone {
    final p = userData.value?['phone'];
    if (p is String && p.trim().isNotEmpty) return p.trim();
    return '—';
  }

  String get displayEmail {
    final e = userData.value?['email'];
    if (e is String && e.trim().isNotEmpty) return e.trim();
    return '—';
  }

  /// Raw list from Firestore (`{ name, phone }` per `user_firestore_setup.dart`).
  List<Map<String, dynamic>> get emergencyContactsList {
    final raw = userData.value?['emergencyContacts'];
    if (raw is! List<dynamic>) return <Map<String, dynamic>>[];
    final out = <Map<String, dynamic>>[];
    for (final e in raw) {
      if (e is Map) {
        final m = Map<String, dynamic>.from(e);
        final name = m['name'] is String ? (m['name'] as String).trim() : '';
        final phone = m['phone'] is String ? (m['phone'] as String).trim() : '';
        out.add(<String, dynamic>{'name': name, 'phone': phone});
      }
    }
    return out;
  }

  /// UI rows: `name`, `phone` (raw), `meta` (display line).
  List<Map<String, String>> get emergencyContactRows {
    return emergencyContactsList.map((m) {
      final name = m['name'] is String ? (m['name'] as String) : '';
      final phone = m['phone'] is String ? (m['phone'] as String) : '';
      return <String, String>{
        'name': name.isEmpty ? 'Contact' : name,
        'phone': phone,
        'meta': phone.isEmpty ? 'EMERGENCY CONTACT' : phone.toUpperCase(),
      };
    }).toList();
  }

  Future<bool> _persistEmergencyContacts(List<Map<String, dynamic>> contacts) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    isSavingContacts.value = true;
    try {
      await _firestore.collection('users').doc(uid).update(<String, dynamic>{
        'emergencyContacts': contacts,
      });
      return true;
    } catch (e, st) {
      debugPrint('persistEmergencyContacts failed: $e\n$st');
      Get.snackbar('Contacts', 'Could not save emergency contacts.');
      return false;
    } finally {
      isSavingContacts.value = false;
    }
  }

  Future<bool> addEmergencyContact({required String name, required String phone}) async {
    final n = name.trim();
    final p = phone.trim();
    if (n.isEmpty || p.isEmpty) {
      Get.snackbar('Contacts', 'Name and phone are required.');
      return false;
    }
    final list = emergencyContactsList.map((e) => Map<String, dynamic>.from(e)).toList();
    list.add(<String, dynamic>{'name': n, 'phone': p});
    return _persistEmergencyContacts(list);
  }

  Future<bool> updateEmergencyContactAt(int index, {required String name, required String phone}) async {
    final n = name.trim();
    final p = phone.trim();
    if (n.isEmpty || p.isEmpty) {
      Get.snackbar('Contacts', 'Name and phone are required.');
      return false;
    }
    final list = emergencyContactsList.map((e) => Map<String, dynamic>.from(e)).toList();
    if (index < 0 || index >= list.length) return false;
    list[index] = <String, dynamic>{'name': n, 'phone': p};
    return _persistEmergencyContacts(list);
  }

  Future<bool> deleteEmergencyContactAt(int index) async {
    final list = emergencyContactsList.map((e) => Map<String, dynamic>.from(e)).toList();
    if (index < 0 || index >= list.length) return false;
    list.removeAt(index);
    return _persistEmergencyContacts(list);
  }

  void showAddEmergencyContactDialog() {
    if (isSavingContacts.value) return;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    Get.dialog<void>(
      AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        title: Text('Add emergency contact', style: Get.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => _disposeDialog(nameCtrl, phoneCtrl), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (isSavingContacts.value) return;
              final ok = await addEmergencyContact(name: nameCtrl.text, phone: phoneCtrl.text);
              if (ok) {
                Get.back<void>();
                nameCtrl.dispose();
                phoneCtrl.dispose();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void showEditEmergencyContactDialog(int index) {
    if (isSavingContacts.value) return;
    final list = emergencyContactsList;
    if (index < 0 || index >= list.length) return;
    final nameCtrl = TextEditingController(text: list[index]['name'] as String? ?? '');
    final phoneCtrl = TextEditingController(text: list[index]['phone'] as String? ?? '');
    Get.dialog<void>(
      AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        title: Text('Edit emergency contact', style: Get.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => _disposeDialog(nameCtrl, phoneCtrl), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (isSavingContacts.value) return;
              final ok = await updateEmergencyContactAt(index, name: nameCtrl.text, phone: phoneCtrl.text);
              if (ok) {
                Get.back<void>();
                nameCtrl.dispose();
                phoneCtrl.dispose();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void confirmDeleteEmergencyContact(int index) {
    if (isSavingContacts.value) return;
    final rows = emergencyContactRows;
    if (index < 0 || index >= rows.length) return;
    Get.dialog<void>(
      AlertDialog(
        backgroundColor: AppTheme.surfaceContainerHigh,
        title: Text('Remove contact?', style: Get.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        content: Text(
          'Remove ${rows[index]['name'] ?? 'this contact'} from emergency contacts?',
          style: Get.textTheme.bodyMedium,
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (isSavingContacts.value) return;
              final ok = await deleteEmergencyContactAt(index);
              if (ok) Get.back<void>();
            },
            child: Text('Remove', style: TextStyle(color: AppTheme.error)),
          ),
        ],
      ),
    );
  }

  void _disposeDialog(TextEditingController a, TextEditingController b) {
    Get.back<void>();
    a.dispose();
    b.dispose();
  }

  /// App active / inactive — other layers should read `users/{uid}.isAvailable`.
  Future<void> toggleActive(bool value) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      await _firestore.collection('users').doc(uid).update(<String, dynamic>{'isAvailable': value});
    } catch (e, st) {
      debugPrint('toggleActive failed: $e\n$st');
      Get.snackbar('Profile', 'Could not update availability.');
    }
  }

  void openEditProfile() {
    Get.toNamed(AppRoutes.editProfile);
  }

  Future<void> updateProfile({
    required String name,
    required String email,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      await _firestore.collection('users').doc(uid).update(<String, dynamic>{
        'name': name,
        'email': email,
      });
    } catch (e, st) {
      debugPrint('updateProfile failed: $e\n$st');
      rethrow;
    }
  }

  Future<void> logout() async {
    await SafetyForegroundService.stopOnLogout();
    try {
      await _auth.signOut();
    } catch (e, st) {
      debugPrint('logout signOut: $e\n$st');
    }
    await AuthUidCache.setUid(null);
    if (Get.isRegistered<AppStateService>()) {
      Get.find<AppStateService>().isLoggedIn.value = false;
      Get.find<AppStateService>().activeSos.value = null;
    }
    if (Get.isRegistered<LocationService>()) {
      await Get.find<LocationService>().stopTracking();
    }
    if (Get.isRegistered<SosService>()) {
      Get.find<SosService>().stopHelperAssignmentWatch();
    }
    Get.offAllNamed(AppRoutes.login);
  }
}
