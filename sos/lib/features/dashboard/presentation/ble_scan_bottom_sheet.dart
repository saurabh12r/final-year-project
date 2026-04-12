import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/services/ble_connection_service.dart';
import '../../../core/theme/app_theme.dart';

class BleScanBottomSheet extends StatefulWidget {
  const BleScanBottomSheet({super.key});

  @override
  State<BleScanBottomSheet> createState() => _BleScanBottomSheetState();
}

class _BleScanBottomSheetState extends State<BleScanBottomSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;
  bool _mounted = false;
  final RxString _searchQuery = ''.obs;
  final TextEditingController _searchCtrl = TextEditingController();

  BleConnectionService get _ble => Get.find<BleConnectionService>();

  @override
  void initState() {
    super.initState();
    _mounted = true;
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    // Start scan when sheet opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_mounted) _ble.startScan();
    });
  }

  @override
  void dispose() {
    _mounted = false;
    _pulseCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _connectTo(DiscoveredDevice device) {
    final name = device.name.isNotEmpty ? device.name : kBleTargetName;
    _ble.stopScan();
    _ble.connect(device.id, displayName: name);
    Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 32,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // ── Drag handle ────────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // ── Title row ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Icon(Icons.bluetooth_searching,
                    color: AppTheme.primary, size: 22),
                const SizedBox(width: 10),
                Text(
                  'CONNECTIVITY',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.4,
                      ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Get.back<void>(),
                  icon: const Icon(Icons.close, color: AppTheme.onSurfaceVariant),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),

          // ── Divider ────────────────────────────────────────────────────
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Divider(height: 1, color: Color(0xFF2A2A2A)),
          ),
          const SizedBox(height: 8),

          // ── Scan status + device list ───────────────────────────────────
          Obx(() {
            final adapterStatus = _ble.bleAdapterStatus.value;
            final error = _ble.scanError.value;
            final scanning = _ble.isScanning.value;
            final allDevices = _ble.scannedDevices;
            
            final query = _searchQuery.value.trim().toLowerCase();
            final devices = query.isEmpty
                ? allDevices
                : allDevices.where((d) {
                    final name = d.name.toLowerCase();
                    final id = d.id.toLowerCase();
                    return name.contains(query) || id.contains(query);
                  }).toList();

            // ── Bluetooth off ───────────────────────────────────────────
            final bool btOff = adapterStatus == BleStatus.poweredOff ||
                error == 'bluetooth_off';
            if (btOff) {
              return _BlockedState(
                icon: Icons.bluetooth_disabled_rounded,
                iconColor: AppTheme.secondary,
                title: 'Bluetooth is Off',
                subtitle:
                    'Please turn on Bluetooth to scan for nearby devices.',
                buttonLabel: 'OPEN SETTINGS',
                onButton: () async {
                  await openAppSettings();
                },
              );
            }

            // ── Permission denied ───────────────────────────────────────
            final bool permDenied =
                adapterStatus == BleStatus.unauthorized ||
                    error == 'permission_denied';
            if (permDenied) {
              return _BlockedState(
                icon: Icons.lock_outline_rounded,
                iconColor: AppTheme.error,
                title: 'Permission Required',
                subtitle:
                    'Bluetooth permission is needed to scan for devices. '
                    'Please grant it in your device settings.',
                buttonLabel: 'OPEN APP SETTINGS',
                onButton: () async {
                  await openAppSettings();
                  // Re-try scan after returning from settings.
                  await Future<void>.delayed(
                      const Duration(milliseconds: 600));
                  _ble.startScan();
                },
              );
            }

            // ── Generic scan error ──────────────────────────────────────
            if (error == 'scan_failed') {
              return _BlockedState(
                icon: Icons.warning_amber_rounded,
                iconColor: AppTheme.error,
                title: 'Scan Failed',
                subtitle:
                    'Could not start scanning. Make sure Bluetooth is on '
                    'and permissions are granted.',
                buttonLabel: 'RETRY',
                onButton: _ble.startScan,
              );
            }

            // ── Normal scan UI ──────────────────────────────────────────
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Scanning indicator
                if (scanning)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    child: Row(
                      children: [
                        AnimatedBuilder(
                          animation: _pulseAnim,
                          builder: (_, __) {
                            if (!_mounted) return const SizedBox.shrink();
                            return Opacity(
                              opacity: _pulseAnim.value,
                              child: const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primary,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Searching for nearby BLE devices…',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: AppTheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),

                // Empty state (stopped scanning, nothing found)
                if (!scanning && devices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.bluetooth_searching,
                          size: 40,
                          color:
                              AppTheme.onSurfaceVariant.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No devices found',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppTheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _ble.startScan,
                          icon: const Icon(Icons.refresh,
                              size: 18, color: AppTheme.primary),
                          label: Text(
                            'SCAN AGAIN',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Device list
                if (allDevices.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      key: const ValueKey('ble_search_field'),
                      controller: _searchCtrl,
                      onChanged: (val) => _searchQuery.value = val,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Filter by name or device ID...',
                        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.5),
                            ),
                        prefixIcon: const Icon(Icons.search, color: AppTheme.onSurfaceVariant, size: 20),
                        suffixIcon: _searchQuery.value.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, color: AppTheme.onSurfaceVariant, size: 20),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _searchQuery.value = '';
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: AppTheme.surfaceContainerHighest.withValues(alpha: 0.2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      ),
                    ),
                  ),

                if (devices.isEmpty && allDevices.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'No devices match your search.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant),
                    ),
                  )
                else if (devices.isNotEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.4,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      itemCount: devices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, i) => _DeviceCard(
                          device: devices[i], onConnect: _connectTo),
                    ),
                  ),

                const SizedBox(height: 8),
              ],
            );
          }),
        ],
      )),
    );
  }
}

// ─── Blocked state (BT off / permission denied / error) ───────────────────────

class _BlockedState extends StatelessWidget {
  const _BlockedState({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onButton,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.12),
            ),
            child: Icon(icon, color: iconColor, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.onSurfaceVariant,
                  height: 1.5,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onButton,
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(buttonLabel),
              style: OutlinedButton.styleFrom(
                foregroundColor: iconColor,
                side: BorderSide(color: iconColor.withValues(alpha: 0.5)),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Device card ──────────────────────────────────────────────────────────────

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.onConnect,
  });

  final DiscoveredDevice device;
  final void Function(DiscoveredDevice) onConnect;

  bool get _isTarget => device.name == kBleTargetName;

  Color _rssiColor(int rssi) {
    if (rssi >= -60) return const Color(0xFF4CAF50);
    if (rssi >= -75) return const Color(0xFFFF9800);
    return AppTheme.error;
  }

  IconData _rssiIcon(int rssi) {
    if (rssi >= -60) return Icons.signal_wifi_4_bar;
    if (rssi >= -75) return Icons.network_wifi_2_bar;
    return Icons.signal_wifi_bad;
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        device.name.isNotEmpty ? device.name : 'Unknown Device';
    final rssi = device.rssi;
    final rssiColor = _rssiColor(rssi);

    // Target device gets a highlighted border; others are dimmed.
    final borderColor = _isTarget
        ? AppTheme.tertiaryContainer.withValues(alpha: 0.5)
        : AppTheme.surfaceContainerHighest.withValues(alpha: 0.4);
    final bgColor = _isTarget
        ? AppTheme.tertiaryContainer.withValues(alpha: 0.06)
        : AppTheme.surfaceContainerLow;
    final nameColor =
        _isTarget ? Colors.white : Colors.white.withValues(alpha: 0.55);
    final chipColor =
        _isTarget ? AppTheme.tertiaryContainer : AppTheme.onSurfaceVariant;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => onConnect(device),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // Signal icon
              Icon(_rssiIcon(rssi),
                  color: _isTarget
                      ? rssiColor
                      : rssiColor.withValues(alpha: 0.5),
                  size: 22),
              const SizedBox(width: 14),

              // Name + id + optional target badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: nameColor,
                                    ),
                          ),
                        ),
                        if (_isTarget) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.tertiaryContainer
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'TARGET',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppTheme.tertiaryContainer,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      device.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.onSurfaceVariant
                                .withValues(alpha: _isTarget ? 1.0 : 0.5),
                            fontSize: 11,
                          ),
                    ),
                  ],
                ),
              ),

              // RSSI badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: rssiColor.withValues(
                      alpha: _isTarget ? 0.15 : 0.07),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$rssi',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: rssiColor
                            .withValues(alpha: _isTarget ? 1.0 : 0.5),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),

              const SizedBox(width: 8),

              // CONNECT chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: _isTarget ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color:
                          chipColor.withValues(alpha: _isTarget ? 0.4 : 0.2)),
                ),
                child: Text(
                  'CONNECT',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: chipColor
                            .withValues(alpha: _isTarget ? 1.0 : 0.5),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
