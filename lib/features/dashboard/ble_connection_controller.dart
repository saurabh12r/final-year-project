import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Target SOS hardware: ESP32-C3 BLE peripheral.
const String kEsp32DeviceName = 'ESP32C3_BLE';

/// Primary scan filter — must match GATT service advertised by the ESP32.
final Guid kEsp32ServiceGuid = Guid('12345678-1234-1234-1234-123456789abc');

const String _prefsKeyBleDeviceRemoteId = 'ble_esp32_device_remote_id';

/// BLE scan, filter, persist, and auto-reconnect for the ESP32 SOS device.
class BleConnectionController extends GetxController {
  /// Scanned ESP32 devices only (deduped by remote ID).
  final RxList<BluetoothDevice> devices = <BluetoothDevice>[].obs;

  /// Latest RSSI per [BluetoothDevice.remoteId] (str) from the active scan.
  final RxMap<String, int> rssiByRemoteId = <String, int>{}.obs;

  final RxBool isScanning = false.obs;

  /// True while the user is connecting from the bottom sheet.
  final RxBool isConnecting = false.obs;

  final RxBool isConnected = false.obs;

  final RxnString connectedDeviceName = RxnString();

  final RxnString connectingDeviceId = RxnString();

  final RxnString scanError = RxnString();

  final RxBool blePermissionsNeedSettings = false.obs;

  StreamSubscription<List<ScanResult>>? _scanResultsSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;

  int? _androidSdkInt;

  BluetoothDevice? _connectedDevice;

  bool _silentReconnectBusy = false;
  Completer<void>? _silentReconnectDone;

  BluetoothDevice? get connectedBluetoothDevice => _connectedDevice;

  @override
  void onInit() {
    super.onInit();
    _adapterSub = FlutterBluePlus.adapterState.listen((state) {
      if (state == BluetoothAdapterState.off) {
        scanError.value = 'Bluetooth is off';
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_tryAutoReconnect());
    });
  }

  @override
  void onClose() {
    unawaited(_stopScanInternal());
    _scanResultsSub?.cancel();
    _adapterSub?.cancel();
    super.onClose();
  }

  /// Manual scan from the bottom sheet: ESP32-only list, continuous updates.
  Future<void> onSheetOpened() async {
    scanError.value = null;
    blePermissionsNeedSettings.value = false;
    devices.clear();
    rssiByRemoteId.clear();
    await _stopScanInternal(completeSilentReconnect: true);
    if (!await _ensureBlePermissions()) {
      isScanning.value = false;
      return;
    }

    final supported = await FlutterBluePlus.isSupported;
    if (!supported) {
      scanError.value = 'Bluetooth LE is not supported on this device';
      return;
    }
    if (FlutterBluePlus.adapterStateNow == BluetoothAdapterState.off) {
      if (Platform.isAndroid) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (e, st) {
          debugPrint('turnOn BLE: $e\n$st');
          scanError.value = 'Please turn on Bluetooth';
          return;
        }
      } else {
        scanError.value = 'Please turn on Bluetooth';
        return;
      }
    }

    _scanResultsSub?.cancel();
    _scanResultsSub = FlutterBluePlus.scanResults.listen(
      _mergeScanResults,
      onError: (Object e, StackTrace st) {
        debugPrint('scanResults: $e\n$st');
        scanError.value = 'Scan error';
      },
    );

    try {
      final useFineLocation = _androidSdkInt != null && _androidSdkInt! < 31;
      await FlutterBluePlus.startScan(
        withServices: [kEsp32ServiceGuid],
        timeout: null,
        androidUsesFineLocation: useFineLocation,
        continuousUpdates: true,
      );
      isScanning.value = true;
    } catch (e, st) {
      debugPrint('startScan: $e\n$st');
      scanError.value = 'Could not start scan';
      isScanning.value = false;
    }
  }

  Future<void> onSheetClosed() async {
    await _stopScanInternal(completeSilentReconnect: true);
    devices.clear();
    rssiByRemoteId.clear();
    isScanning.value = false;
    scanError.value = null;
    blePermissionsNeedSettings.value = false;
  }

  Future<void> _stopScanInternal({bool completeSilentReconnect = true}) async {
    try {
      if (FlutterBluePlus.isScanningNow) {
        await FlutterBluePlus.stopScan();
      }
    } catch (e, st) {
      debugPrint('stopScan: $e\n$st');
    }
    await _scanResultsSub?.cancel();
    _scanResultsSub = null;
    if (completeSilentReconnect) {
      final c = _silentReconnectDone;
      if (c != null && !c.isCompleted) {
        c.complete();
      }
    }
  }

  Future<void> openBleAppSettings() async {
    await openAppSettings();
  }

  Future<bool> _ensureBlePermissions() async {
    _androidSdkInt = null;
    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      if (status.isGranted || status.isLimited) return true;
      if (status.isPermanentlyDenied || status.isRestricted) {
        blePermissionsNeedSettings.value = true;
        scanError.value =
            'Bluetooth access is off. Open Settings and allow Bluetooth for this app to scan for devices.';
        return false;
      }
      scanError.value = 'Bluetooth permission is required to scan for nearby devices.';
      return false;
    }

    if (Platform.isAndroid) {
      _androidSdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;

      final scan = await Permission.bluetoothScan.request();
      final connect = await Permission.bluetoothConnect.request();

      if (scan.isPermanentlyDenied || connect.isPermanentlyDenied) {
        blePermissionsNeedSettings.value = true;
        scanError.value =
            'Bluetooth is blocked for this app. Open Settings → Permissions and allow Nearby devices / Bluetooth.';
        return false;
      }
      if (!scan.isGranted || !connect.isGranted) {
        scanError.value = 'Bluetooth permissions are required to find and connect to devices.';
        return false;
      }

      final sdk = _androidSdkInt!;
      if (sdk < 31) {
        final loc = await Permission.locationWhenInUse.request();
        if (loc.isPermanentlyDenied) {
          blePermissionsNeedSettings.value = true;
          scanError.value =
              'Location is required to scan for Bluetooth devices on this Android version. Open Settings and allow Location.';
          return false;
        }
        if (!loc.isGranted) {
          scanError.value =
              'Location permission is required to discover nearby Bluetooth devices on Android 10 and older.';
          return false;
        }
      }
      return true;
    }

    return true;
  }

  /// Permissions for background-style reconnect without surfacing [scanError] on the dashboard.
  Future<bool> _ensureBlePermissionsSilent() async {
    _androidSdkInt = null;
    if (Platform.isIOS) {
      final status = await Permission.bluetooth.status;
      if (status.isGranted || status.isLimited) return true;
      final req = await Permission.bluetooth.request();
      return req.isGranted || req.isLimited;
    }
    if (Platform.isAndroid) {
      _androidSdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
      final scan = await Permission.bluetoothScan.request();
      final connect = await Permission.bluetoothConnect.request();
      if (!scan.isGranted || !connect.isGranted) return false;
      final sdk = _androidSdkInt!;
      if (sdk < 31) {
        final loc = await Permission.locationWhenInUse.request();
        return loc.isGranted;
      }
      return true;
    }
    return true;
  }

  bool _matchesEsp32Filter(ScanResult r) {
    final adv = r.advertisementData;
    final nameFromDevice = r.device.platformName;
    final nameFromAdv = adv.advName;
    final name = nameFromDevice.isNotEmpty ? nameFromDevice : nameFromAdv;
    if (name == kEsp32DeviceName) return true;

    for (final u in adv.serviceUuids) {
      if (u == kEsp32ServiceGuid) return true;
    }
    return false;
  }

  void _mergeScanResults(List<ScanResult> results) {
    final map = <String, ScanResult>{};
    for (final r in results) {
      if (!_matchesEsp32Filter(r)) continue;
      map[r.device.remoteId.str] = r;
    }
    final sorted = map.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));
    devices.assignAll(sorted.map((e) => e.device));
    final nextRssi = <String, int>{};
    for (final r in sorted) {
      nextRssi[r.device.remoteId.str] = r.rssi;
    }
    rssiByRemoteId.assignAll(nextRssi);
  }

  String _displayNameForScan(ScanResult r) {
    final n = r.device.platformName.isNotEmpty ? r.device.platformName : r.advertisementData.advName;
    if (n.isNotEmpty) return n;
    return kEsp32DeviceName;
  }

  String _displayNameForDevice(BluetoothDevice d) {
    if (d.platformName.isNotEmpty) return d.platformName;
    return kEsp32DeviceName;
  }

  Future<void> _tryAutoReconnect() async {
    if (isConnected.value || isConnecting.value || _silentReconnectBusy) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKeyBleDeviceRemoteId);
    if (saved == null || saved.isEmpty) return;

    if (!await _ensureBlePermissionsSilent()) {
      debugPrint('BLE auto-reconnect: permissions not granted');
      return;
    }
    if (!await FlutterBluePlus.isSupported) return;
    if (FlutterBluePlus.adapterStateNow == BluetoothAdapterState.off) return;

    _silentReconnectBusy = true;
    _silentReconnectDone = Completer<void>();
    final done = _silentReconnectDone!;
    StreamSubscription<List<ScanResult>>? sub;
    Timer? watchdog;
    var reconnectHandled = false;

    Future<void> onHit(ScanResult r) async {
      if (reconnectHandled) return;
      if (isConnected.value || isConnecting.value) {
        if (!done.isCompleted) done.complete();
        return;
      }
      if (r.device.remoteId.str != saved) return;
      if (!_matchesEsp32Filter(r)) return;

      reconnectHandled = true;
      try {
        await _stopScanInternal(completeSilentReconnect: false);
        watchdog?.cancel();
        await _connectDevice(
          r.device,
          displayName: _displayNameForScan(r),
          silent: true,
        );
      } catch (e, st) {
        debugPrint('auto-reconnect connect: $e\n$st');
      } finally {
        if (!done.isCompleted) done.complete();
      }
    }

    try {
      sub = FlutterBluePlus.scanResults.listen((list) {
        for (final r in list) {
          unawaited(onHit(r));
        }
      });

      final useFineLocation = _androidSdkInt != null && _androidSdkInt! < 31;
      watchdog = Timer(const Duration(seconds: 14), () {
        if (reconnectHandled) return;
        if (!done.isCompleted) done.complete();
      });

      // Target the saved peripheral by ID; filter confirms it is still the ESP32.
      await FlutterBluePlus.startScan(
        withRemoteIds: [saved],
        timeout: const Duration(seconds: 12),
        continuousUpdates: false,
        androidUsesFineLocation: useFineLocation,
      );

      await done.future;
    } catch (e, st) {
      debugPrint('auto-reconnect scan: $e\n$st');
    } finally {
      watchdog?.cancel();
      await sub?.cancel();
      if (!done.isCompleted) done.complete();
      _silentReconnectDone = null;
      await _stopScanInternal(completeSilentReconnect: false);
      _silentReconnectBusy = false;
    }
  }

  Future<void> _persistSavedDeviceId(String remoteId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyBleDeviceRemoteId, remoteId);
  }

  /// User picked a device in the sheet, or internal auto-connect.
  Future<void> connectTo(BluetoothDevice device) async {
    if (isConnecting.value) return;

    isConnecting.value = true;
    connectingDeviceId.value = device.remoteId.str;
    scanError.value = null;

    try {
      await _stopScanInternal(completeSilentReconnect: true);
      isScanning.value = false;

      await _connectDevice(
        device,
        displayName: _displayNameForDevice(device),
        silent: false,
      );
    } finally {
      isConnecting.value = false;
      connectingDeviceId.value = null;
    }
  }

  Future<void> _connectDevice(
    BluetoothDevice device, {
    required String displayName,
    required bool silent,
  }) async {
    if (isConnected.value && _connectedDevice?.remoteId == device.remoteId) return;

    final existing = _connectedDevice;
    if (existing != null && existing.remoteId.str != device.remoteId.str) {
      try {
        await existing.disconnect();
      } catch (e, st) {
        debugPrint('disconnect before connect: $e\n$st');
      }
      _connectedDevice = null;
      isConnected.value = false;
      connectedDeviceName.value = null;
    }

    try {
      await device.connect(
        license: License.free,
        timeout: const Duration(seconds: 25),
      );

      _connectedDevice = device;
      connectedDeviceName.value = displayName;
      isConnected.value = true;

      await _persistSavedDeviceId(device.remoteId.str);

      if (!silent) {
        if (Get.isBottomSheetOpen == true) {
          Get.back<void>();
        }
        Get.snackbar('Bluetooth', 'Connected to $displayName');
      }
    } catch (e, st) {
      debugPrint('connect: $e\n$st');
      if (!silent) {
        scanError.value = 'Connection failed. Try again.';
        Get.snackbar('Bluetooth', 'Could not connect to device');
        await onSheetOpened();
      }
    }
  }

  Future<void> disconnect() async {
    final d = _connectedDevice;
    if (d == null) return;
    try {
      await d.disconnect();
    } catch (e, st) {
      debugPrint('disconnect: $e\n$st');
    } finally {
      _connectedDevice = null;
      isConnected.value = false;
      connectedDeviceName.value = null;
    }
  }
}
