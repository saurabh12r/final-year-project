import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../routes/app_routes.dart';
import 'app_state_service.dart';
import 'sos_hardware_trigger.dart';

// ─── ANSI colour helpers (visible in VS Code / Android Studio terminals) ──────

const String _r = '\x1B[0m';         // reset
const String _cyan = '\x1B[96m';     // bright cyan   — incoming BLE data
const String _green = '\x1B[92m';    // bright green  — connected
const String _yellow = '\x1B[93m';   // bright yellow — disconnected / warning
const String _red = '\x1B[91m';      // bright red    — SOS trigger
const String _bold = '\x1B[1m';      // bold

void _bleLog(String msg) => debugPrint('$_bold[BLE]$_r $msg');
void _bleData(String msg) => debugPrint('$_cyan$_bold[BLE DATA]$_r$_cyan $msg$_r');
void _bleOk(String msg) => debugPrint('$_green$_bold[BLE ✓]$_r$_green $msg$_r');
void _bleWarn(String msg) => debugPrint('$_yellow$_bold[BLE ⚠]$_r$_yellow $msg$_r');
void _bleSos(String msg) => debugPrint('$_red$_bold[BLE 🚨 SOS]$_r$_red $msg$_r');

// ─── Constants ────────────────────────────────────────────────────────────────

const String kBleDevicePrefsKey = 'ble_device_id';
const String kBleEnabledKey = 'ble_service_enabled';
const String kBleServiceUuid = '12345678-1234-1234-1234-123456789abc';
const String kBleCharUuid = '87654321-4321-4321-4321-cba987654321';
const String kBleTargetName = 'ESP32C3_BLE';

// ─── Service ──────────────────────────────────────────────────────────────────

/// Singleton BLE service.
///
/// • Scans and filters by [kBleTargetName].
/// • Connects directly by device id, auto-reconnects on drop.
/// • Subscribes to notify characteristic and fires SOS when "1" is received.
/// • Does NOT rely on a foreground/background service.
class BleConnectionService extends GetxService {
  // ── Reactive state ─────────────────────────────────────────────────────────

  final RxBool isConnected = false.obs;
  final RxBool isConnecting = false.obs;
  final RxBool isScanning = false.obs;
  final RxBool bleEnabled = true.obs;
  final Rx<BleStatus> bleAdapterStatus = Rx<BleStatus>(BleStatus.unknown);
  final RxnString connectedDeviceId = RxnString();
  final RxnString connectedDeviceName = RxnString();
  final RxnString scanError = RxnString();
  final RxList<DiscoveredDevice> scannedDevices = <DiscoveredDevice>[].obs;

  // ── Private fields ─────────────────────────────────────────────────────────

  final FlutterReactiveBle _ble = FlutterReactiveBle();

  String? _targetDeviceId;
  String? _targetDeviceName;

  StreamSubscription<BleStatus>? _statusSub;
  StreamSubscription<ConnectionStateUpdate>? _connectionSub;
  StreamSubscription<List<int>>? _notifySub;
  StreamSubscription<DiscoveredDevice>? _scanSub;

  Timer? _reconnectTimer;
  Timer? _scanThrottle;

  bool _intentionalDisconnect = false;

  final Map<String, DiscoveredDevice> _scanMap = {};

  DateTime? _lastSosTrigger;

  static const Duration _kSosDebounce = Duration(seconds: 2);
  static const Duration _kReconnectDelay = Duration(seconds: 5);
  static const Duration _kConnectionTimeout = Duration(seconds: 30);

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    _statusSub = _ble.statusStream.listen(_onBleAdapterStatus);
  }

  @override
  void onReady() {
    super.onReady();
    unawaited(_loadEnabledAndAutoConnect());
  }

  Future<void> _loadEnabledAndAutoConnect() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(kBleEnabledKey) ?? true;
    bleEnabled.value = enabled;
    if (enabled) await _autoConnectIfSaved();
  }

  @override
  Future<void> onClose() async {
    await _statusSub?.cancel();
    await stopScan();
    await _cleanupConnection();
    super.onClose();
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Start BLE scan — shows ALL nearby BLE devices (no name filter).
  Future<void> startScan() async {
    await stopScan();
    _scanMap.clear();
    scannedDevices.clear();
    scanError.value = null;

    // Request permissions; don't block the scan if the check is inconclusive —
    // let the stream's onError surface real failures instead.
    await _ensurePermissions(forScan: true);

    isScanning.value = true;
    _bleLog('Scan started');

    try {
      _scanSub = _ble
          .scanForDevices(withServices: const [], scanMode: ScanMode.balanced)
          .listen(
            _onDeviceDiscovered,
            onError: (Object e) {
              final msg = e.toString().toLowerCase();
              _bleWarn('Scan error: $e');
              isScanning.value = false;
              if (msg.contains('permission') || msg.contains('unauthori')) {
                scanError.value = 'permission_denied';
              } else if (msg.contains('powered off') ||
                  msg.contains('bluetooth off') ||
                  msg.contains('disabled')) {
                scanError.value = 'bluetooth_off';
              } else {
                scanError.value = 'scan_failed';
              }
            },
          );
    } catch (e, st) {
      _bleWarn('startScan threw: $e\n$st');
      isScanning.value = false;
      // Classify the exception.
      final msg = e.toString().toLowerCase();
      if (msg.contains('permission') || msg.contains('unauthori')) {
        scanError.value = 'permission_denied';
      } else if (msg.contains('powered') || msg.contains('disabled')) {
        scanError.value = 'bluetooth_off';
      } else {
        scanError.value = 'scan_failed';
      }
    }
  }

  Future<void> stopScan() async {
    _scanThrottle?.cancel();
    _scanThrottle = null;
    await _scanSub?.cancel();
    _scanSub = null;
    isScanning.value = false;
  }

  /// Connect to [deviceId]. Saves id + name for auto-reconnect on next start.
  Future<void> connect(String deviceId, {String? displayName}) async {
    if (deviceId.isEmpty) return;

    if (_targetDeviceId == deviceId &&
        (isConnected.value || isConnecting.value)) {
      _bleWarn('Already connected/connecting to $deviceId — skipped');
      return;
    }

    await _cleanupConnection();
    _targetDeviceId = deviceId;
    _targetDeviceName = displayName ?? kBleTargetName;
    _intentionalDisconnect = false;
    await _saveDeviceId(deviceId);

    // Tell the foreground-service isolate to connect too so BLE persists when
    // the app is swiped away (the FG isolate may have started before the user
    // paired the device and therefore skipped auto-connect).
    _sendToFgTask({'ble_connect': deviceId});

    await _doConnect(deviceId);
  }

  /// Intentional disconnect — clears saved device id.
  Future<void> disconnect() async {
    _intentionalDisconnect = true;
    await _clearSavedDeviceId();
    await _cleanupConnection();
    _targetDeviceId = null;
    _targetDeviceName = null;
    _sendToFgTask({'ble_disconnect': true});
    _bleWarn('Disconnected (user requested)');
  }

  /// Enable or disable the entire BLE service (persisted across restarts).
  ///
  /// When disabled the connection and scan stop immediately. The saved device
  /// id is preserved so the service reconnects automatically when re-enabled.
  /// The foreground-service isolate is notified via IPC so background BLE also
  /// stops/starts without restarting the foreground service.
  Future<void> setBleEnabled(bool enabled) async {
    if (bleEnabled.value == enabled) return;
    bleEnabled.value = enabled;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kBleEnabledKey, enabled);

    if (!enabled) {
      await stopScan();
      // Soft-stop: pause connection but keep _targetDeviceId for re-enable.
      _intentionalDisconnect = true;
      await _cleanupConnection();
      _bleWarn('BLE service disabled by user');
    } else {
      _intentionalDisconnect = false;
      _bleLog('BLE service enabled by user');
      await _autoConnectIfSaved();
    }

    // Notify the foreground-service isolate so background BLE reflects the change.
    _sendToFgTask({'ble_enabled': enabled});
  }

  /// Fire-and-forget IPC to the foreground-service isolate.
  void _sendToFgTask(Map<String, dynamic> data) {
    if (kIsWeb || Platform.isIOS) return;
    try {
      FlutterForegroundTask.sendDataToTask(data);
    } catch (e) {
      _bleWarn('sendDataToTask failed: $e');
    }
  }

  /// Optional raw stream hook for custom listeners.
  Stream<List<int>>? listenToCharacteristic() {
    final id = connectedDeviceId.value;
    if (id == null) return null;
    return _ble.subscribeToCharacteristic(
      QualifiedCharacteristic(
        deviceId: id,
        serviceId: Uuid.parse(kBleServiceUuid),
        characteristicId: Uuid.parse(kBleCharUuid),
      ),
    );
  }

  // ── Scan internals ─────────────────────────────────────────────────────────

  void _onDeviceDiscovered(DiscoveredDevice device) {
    // Accept every device — strict name filtering was hiding the ESP32 when its
    // name arrived in a later advertisement packet or with minor variations.
    _scanMap[device.id] = device;
    _scanThrottle?.cancel();
    _scanThrottle = Timer(const Duration(milliseconds: 300), () {
      // Sort: target device first, then by signal strength.
      final sorted = _scanMap.values.toList()
        ..sort((a, b) {
          final aIsTarget = a.name == kBleTargetName ? 0 : 1;
          final bIsTarget = b.name == kBleTargetName ? 0 : 1;
          if (aIsTarget != bIsTarget) return aIsTarget - bIsTarget;
          return b.rssi.compareTo(a.rssi);
        });
      scannedDevices.assignAll(sorted);
    });
  }

  // ── Connection internals ───────────────────────────────────────────────────

  Future<void> _autoConnectIfSaved() async {
    if (!bleEnabled.value) return;
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(kBleDevicePrefsKey);
    if (savedId != null && savedId.isNotEmpty) {
      _bleLog('Auto-connecting to saved device $savedId');
      await connect(savedId);
    }
  }

  Future<void> _doConnect(String deviceId) async {
    if (isConnecting.value) return;

    if (!await _ensurePermissions(forScan: false)) {
      _bleWarn('Connect aborted — permissions not granted');
      return;
    }

    isConnecting.value = true;
    _bleLog('Connecting to $deviceId…');

    try {
      _connectionSub = _ble
          .connectToDevice(
            id: deviceId,
            connectionTimeout: _kConnectionTimeout,
          )
          .listen(
            _onConnectionStateUpdate,
            onError: (Object e, StackTrace st) {
              _bleWarn('Connection stream error: $e');
              isConnecting.value = false;
              _scheduleReconnect();
            },
          );
    } catch (e, st) {
      _bleWarn('connectToDevice threw: $e\n$st');
      isConnecting.value = false;
      _scheduleReconnect();
    }
  }

  void _onConnectionStateUpdate(ConnectionStateUpdate update) {
    switch (update.connectionState) {
      case DeviceConnectionState.connected:
        isConnecting.value = false;
        isConnected.value = true;
        connectedDeviceId.value = update.deviceId;
        connectedDeviceName.value = _targetDeviceName ?? kBleTargetName;
        _cancelReconnectTimer();
        _bleOk('Connected to ${update.deviceId}');
        unawaited(_subscribeToNotifications(update.deviceId));

      case DeviceConnectionState.disconnected:
        final wasConnected = isConnected.value;
        isConnecting.value = false;
        isConnected.value = false;
        connectedDeviceId.value = null;
        connectedDeviceName.value = null;
        unawaited(_notifySub?.cancel());
        _notifySub = null;
        if (wasConnected) {
          _bleWarn('Disconnected from ${update.deviceId}');
        }
        if (!_intentionalDisconnect && _targetDeviceId != null) {
          _scheduleReconnect();
        }

      default:
        break;
    }
  }

  // ── Notification subscription ──────────────────────────────────────────────

  Future<void> _subscribeToNotifications(String deviceId) async {
    await _notifySub?.cancel();
    _notifySub = null;

    try {
      await _ble.discoverAllServices(deviceId);

      _notifySub = _ble
          .subscribeToCharacteristic(
            QualifiedCharacteristic(
              deviceId: deviceId,
              serviceId: Uuid.parse(kBleServiceUuid),
              characteristicId: Uuid.parse(kBleCharUuid),
            ),
          )
          .listen(
            _onNotificationData,
            onError: (Object e) {
              _bleWarn('Notification stream error: $e');
            },
            cancelOnError: false,
          );

      _bleOk('Subscribed to characteristic notifications');
    } catch (e, st) {
      _bleWarn('Failed to subscribe: $e\n$st');
    }
  }

  void _onNotificationData(List<int> data) {
    final value = utf8.decode(data, allowMalformed: true).trim();
    final hex = data
        .map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}')
        .join(', ');
    // Cyan + bold for every incoming byte packet.
    _bleData('raw=[$hex]  decoded="$value"');

    // Accept ASCII "1" (0x31) OR raw integer byte 0x01 — both mean "trigger SOS".
    final isOne = value == '1' || (data.length == 1 && data[0] == 0x01);
    if (isOne) _handleSosTrigger();
  }

  // ── SOS trigger ────────────────────────────────────────────────────────────

  void _handleSosTrigger() {
    final now = DateTime.now();
    if (_lastSosTrigger != null &&
        now.difference(_lastSosTrigger!) < _kSosDebounce) {
      _bleWarn('SOS debounced — fired within ${_kSosDebounce.inSeconds}s');
      return;
    }
    _lastSosTrigger = now;
    _bleSos('Triggered!');
    unawaited(_executeSosTrigger());
  }

  Future<void> _executeSosTrigger() async {
    final result = await SosHardwareTrigger.triggerFromBleHardware();
    if (!result.ok || result.sosId == null) {
      _bleSos('Trigger failed: ${result.message}');
      return;
    }
    _bleSos('Created — sosId=${result.sosId}');

    if (Get.isRegistered<AppStateService>()) {
      Get.find<AppStateService>().activeSos.value =
          ActiveSos(id: result.sosId!, role: SosRole.sender);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.currentRoute != AppRoutes.sosSender) {
        Get.offAllNamed(AppRoutes.sosSender);
      }
    });
  }

  // ── Auto-reconnect ─────────────────────────────────────────────────────────

  void _scheduleReconnect() {
    _cancelReconnectTimer();
    if (_intentionalDisconnect || _targetDeviceId == null) return;
    _reconnectTimer = Timer(_kReconnectDelay, () {
      if (!_intentionalDisconnect &&
          !isConnected.value &&
          !isConnecting.value &&
          _targetDeviceId != null) {
        _bleLog('Reconnecting to $_targetDeviceId…');
        unawaited(_doConnect(_targetDeviceId!));
      }
    });
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  void _onBleAdapterStatus(BleStatus status) {
    bleAdapterStatus.value = status;
    _bleLog('Adapter status → $status');
    if (status == BleStatus.ready &&
        bleEnabled.value &&
        !isConnected.value &&
        !isConnecting.value &&
        !_intentionalDisconnect &&
        _targetDeviceId != null) {
      unawaited(_doConnect(_targetDeviceId!));
    }
  }

  Future<void> _cleanupConnection() async {
    _cancelReconnectTimer();
    await _notifySub?.cancel();
    _notifySub = null;
    await _connectionSub?.cancel();
    _connectionSub = null;
    isConnected.value = false;
    isConnecting.value = false;
    connectedDeviceId.value = null;
    connectedDeviceName.value = null;
  }

  // ── Permissions ────────────────────────────────────────────────────────────

  Future<bool> _ensurePermissions({required bool forScan}) async {
    if (kIsWeb) return false;
    try {
      if (Platform.isIOS) {
        final s = await Permission.bluetooth.request();
        return s.isGranted || s.isLimited;
      }
      if (Platform.isAndroid) {
        final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
        if (sdkInt >= 31) {
          final connect = await Permission.bluetoothConnect.request();
          if (forScan) {
            final scan = await Permission.bluetoothScan.request();
            return connect.isGranted && scan.isGranted;
          }
          return connect.isGranted;
        } else {
          final loc = await Permission.locationWhenInUse.request();
          return loc.isGranted;
        }
      }
      return true;
    } catch (e) {
      _bleWarn('Permission check failed: $e');
      return false;
    }
  }

  // ── SharedPreferences ──────────────────────────────────────────────────────

  Future<void> _saveDeviceId(String deviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kBleDevicePrefsKey, deviceId);
  }

  Future<void> _clearSavedDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kBleDevicePrefsKey);
  }
}
