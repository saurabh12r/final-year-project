import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../features/auth/user_firestore_setup.dart';

class LocationService extends GetxService {
  final RxBool isTracking = false.obs;
  final Rxn<Position> lastPosition = Rxn<Position>();
  Position? _lastSyncedPosition;

  StreamSubscription<Position>? _positionSub;
  DateTime? _lastWriteAt;

  static const Duration _minWriteInterval = Duration(seconds: 30);
  static const double _minDistanceMetersForWrite = 15.0;

  Future<void> startTracking() async {
    if (isTracking.value) return;

    final hasPermission = await _ensureLocationAccess();
    if (!hasPermission) return;

    final settings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 15,
    );

    _positionSub?.cancel();
    _positionSub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (position) async {
        await _pushLocationIfNeeded(position);
      },
      onError: (Object e, StackTrace st) {
        debugPrint('Location stream error: $e\n$st');
      },
    );

    isTracking.value = true;
  }

  Future<void> stopTracking() async {
    await _positionSub?.cancel();
    _positionSub = null;
    isTracking.value = false;
  }

  /// One-shot high-accuracy fix (e.g. SOS trigger). Returns null if permission/GPS fails.
  Future<Position?> getCurrentPosition() async {
    final ok = await _ensureLocationAccess();
    if (!ok) return null;
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e, st) {
      debugPrint('getCurrentPosition failed: $e\n$st');
      return null;
    }
  }

  Future<bool> _ensureLocationAccess() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Get.snackbar('Location', 'Please enable GPS / location services');
        return false;
      }

      // Foreground access: permission_handler + open app Settings if permanently denied.
      var status = await Permission.location.status;
      if (status.isDenied) {
        status = await Permission.location.request();
      }

      if (status.isPermanentlyDenied) {
        Get.snackbar('Location', 'Allow location access in Settings to continue');
        await openAppSettings();
        return false;
      }

      if (!status.isGranted) {
        Get.snackbar('Location', 'Location permission denied');
        return false;
      }

      var geo = await Geolocator.checkPermission();
      if (geo == LocationPermission.denied) {
        geo = await Geolocator.requestPermission();
      }
      if (geo == LocationPermission.deniedForever) {
        Get.snackbar('Location', 'Allow location access in Settings to continue');
        await openAppSettings();
        return false;
      }
      if (geo == LocationPermission.denied) {
        Get.snackbar('Location', 'Location permission denied');
        return false;
      }

      return true;
    } catch (e, st) {
      debugPrint('Location permission flow failed: $e\n$st');
      Get.snackbar('Location', 'Could not request location permission');
      return false;
    }
  }

  Future<void> _pushLocationIfNeeded(Position position) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final now = DateTime.now();
    final tooSoon = _lastWriteAt != null && now.difference(_lastWriteAt!) < _minWriteInterval;
    if (tooSoon && !_hasMovedEnough(position)) {
      return;
    }

    try {
      await UserFirestoreSetup.updateUserLocation(
        uid: user.uid,
        lat: position.latitude,
        lng: position.longitude,
      );
      _lastWriteAt = now;
      _lastSyncedPosition = position;
      lastPosition.value = position;
    } catch (e, st) {
      debugPrint('Location Firestore update failed: $e\n$st');
    }
  }

  bool _hasMovedEnough(Position current) {
    final prev = _lastSyncedPosition;
    if (prev == null) return true;
    final moved = Geolocator.distanceBetween(
      prev.latitude,
      prev.longitude,
      current.latitude,
      current.longitude,
    );
    return moved >= _minDistanceMetersForWrite;
  }

  @override
  void onClose() {
    _positionSub?.cancel();
    super.onClose();
  }
}
