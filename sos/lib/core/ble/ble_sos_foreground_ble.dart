import 'dart:async';
import 'dart:convert' show utf8;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/sos_hardware_trigger.dart';

// ─── Constants (mirror of ble_connection_service.dart) ────────────────────────
// Kept here to avoid importing GetX / widget packages into this isolate.
const String _kDevicePrefsKey = 'ble_device_id';
const String _kEnabledKey = 'ble_service_enabled';
const String _kServiceUuid = '12345678-1234-1234-1234-123456789abc';
const String _kCharUuid = '87654321-4321-4321-4321-cba987654321';

// ─── Service ──────────────────────────────────────────────────────────────────

/// BLE connection + SOS trigger that runs inside the **foreground-service isolate**.
///
/// Works identically to [BleConnectionService] but has zero GetX / Flutter-UI
/// dependencies so it survives when the app is swiped away.
///
/// Lifecycle:
///   [start] → reads saved deviceId → connects → subscribes to notifications
///   On "1" / 0x01 → [SosHardwareTrigger.triggerFromBleHardware]
///   On disconnect → auto-reconnects every [_kReconnectDelay]
///   [stop]  → cancels everything cleanly
final class BleSosForegroundBle {
  BleSosForegroundBle._();

  static final BleSosForegroundBle instance = BleSosForegroundBle._();

  final FlutterReactiveBle _ble = FlutterReactiveBle();

  String? _deviceId;

  StreamSubscription<ConnectionStateUpdate>? _connectionSub;
  StreamSubscription<List<int>>? _notifySub;
  Timer? _reconnectTimer;

  bool _stopped = false;
  DateTime? _lastSosTrigger;

  static const Duration _kSosDebounce = Duration(seconds: 2);
  static const Duration _kReconnectDelay = Duration(seconds: 5);
  static const Duration _kConnectionTimeout = Duration(seconds: 30);

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<void> start() async {
    _stopped = false;
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_kEnabledKey) ?? true;
    if (!enabled) {
      debugPrint('[BLE][FG] BLE service is disabled — skipping');
      return;
    }
    await _tryConnect();
  }

  /// Called via IPC when the user connects a device from the main isolate.
  /// Immediately begins connecting to [deviceId] in this isolate too.
  Future<void> connectTo(String deviceId) async {
    _stopped = false;
    _deviceId = deviceId;
    _cancelReconnectTimer();
    await _connectionSub?.cancel();
    _connectionSub = null;
    await _notifySub?.cancel();
    _notifySub = null;
    debugPrint('[BLE][FG] connectTo triggered via IPC — $deviceId');
    await _doConnect(deviceId);
  }

  /// Called via IPC when the user intentionally disconnects from the main isolate.
  Future<void> disconnectAll() async {
    _stopped = true;
    _deviceId = null;
    _cancelReconnectTimer();
    await _notifySub?.cancel();
    _notifySub = null;
    await _connectionSub?.cancel();
    _connectionSub = null;
    debugPrint('[BLE][FG] disconnected via IPC');
  }

  Future<void> stop() async {
    _stopped = true;
    _cancelReconnectTimer();
    await _notifySub?.cancel();
    _notifySub = null;
    await _connectionSub?.cancel();
    _connectionSub = null;
    debugPrint('[BLE][FG] stopped');
  }

  // ── Connection ─────────────────────────────────────────────────────────────

  Future<void> _tryConnect() async {
    if (_stopped) return;

    final prefs = await SharedPreferences.getInstance();
    final deviceId = prefs.getString(_kDevicePrefsKey);

    if (deviceId == null || deviceId.isEmpty) {
      debugPrint('[BLE][FG] no saved device — BLE skipped');
      return;
    }

    _deviceId = deviceId;
    await _doConnect(deviceId);
  }

  Future<void> _doConnect(String deviceId) async {
    if (_stopped) return;

    // Clean up any existing subscription before reconnecting.
    await _connectionSub?.cancel();
    _connectionSub = null;

    debugPrint('[BLE][FG] connecting to $deviceId…');

    try {
      _connectionSub = _ble
          .connectToDevice(
            id: deviceId,
            connectionTimeout: _kConnectionTimeout,
          )
          .listen(
            _onConnectionState,
            onError: (Object e, StackTrace st) {
              debugPrint('[BLE][FG] connection error: $e');
              _scheduleReconnect();
            },
          );
    } catch (e, st) {
      debugPrint('[BLE][FG] connectToDevice threw: $e\n$st');
      _scheduleReconnect();
    }
  }

  void _onConnectionState(ConnectionStateUpdate update) {
    switch (update.connectionState) {
      case DeviceConnectionState.connected:
        debugPrint('[BLE][FG] ✓ connected to ${update.deviceId}');
        _cancelReconnectTimer();
        unawaited(_subscribeToNotifications(update.deviceId));

      case DeviceConnectionState.disconnected:
        debugPrint('[BLE][FG] disconnected from ${update.deviceId}');
        unawaited(_notifySub?.cancel());
        _notifySub = null;
        if (!_stopped && _deviceId != null) _scheduleReconnect();

      default:
        break;
    }
  }

  // ── Characteristic subscription ────────────────────────────────────────────

  Future<void> _subscribeToNotifications(String deviceId) async {
    await _notifySub?.cancel();
    _notifySub = null;

    try {
      await _ble.discoverAllServices(deviceId);

      _notifySub = _ble
          .subscribeToCharacteristic(
            QualifiedCharacteristic(
              deviceId: deviceId,
              serviceId: Uuid.parse(_kServiceUuid),
              characteristicId: Uuid.parse(_kCharUuid),
            ),
          )
          .listen(
            _onData,
            onError: (Object e) {
              debugPrint('[BLE][FG] notify stream error: $e');
            },
            cancelOnError: false,
          );

      debugPrint('[BLE][FG] subscribed to notifications');
    } catch (e, st) {
      debugPrint('[BLE][FG] subscribe failed: $e\n$st');
    }
  }

  // ── Data handler ───────────────────────────────────────────────────────────

  void _onData(List<int> data) {
    final value = utf8.decode(data, allowMalformed: true).trim();
    final hex = data
        .map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}')
        .join(', ');
    debugPrint('[BLE][FG] received raw=[$hex]  decoded="$value"');

    // Accept ASCII "1" (0x31) OR raw byte 0x01.
    final isOne = value == '1' || (data.length == 1 && data[0] == 0x01);
    if (isOne) _triggerSos();
  }

  // ── SOS trigger ────────────────────────────────────────────────────────────

  void _triggerSos() {
    final now = DateTime.now();
    if (_lastSosTrigger != null &&
        now.difference(_lastSosTrigger!) < _kSosDebounce) {
      debugPrint('[BLE][FG] SOS debounced');
      return;
    }
    _lastSosTrigger = now;
    debugPrint('[BLE][FG] 🚨 SOS triggered from background BLE!');
    unawaited(_executeSosTrigger());
  }

  Future<void> _executeSosTrigger() async {
    final result = await SosHardwareTrigger.triggerFromBleHardware();
    if (!result.ok) {
      debugPrint('[BLE][FG] SOS trigger failed: ${result.message}');
      return;
    }
    debugPrint('[BLE][FG] 🚨 SOS created — sosId=${result.sosId}');
    // Navigation happens automatically when the user opens the app:
    // DashboardController reads activeSOSId from Firestore and redirects.
  }

  // ── Reconnect ──────────────────────────────────────────────────────────────

  void _scheduleReconnect() {
    _cancelReconnectTimer();
    if (_stopped || _deviceId == null) return;
    _reconnectTimer = Timer(_kReconnectDelay, () {
      if (!_stopped && _deviceId != null) {
        debugPrint('[BLE][FG] reconnecting to $_deviceId…');
        unawaited(_doConnect(_deviceId!));
      }
    });
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }
}
