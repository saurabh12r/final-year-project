import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../ble_connection_controller.dart';

/// Modal content: live BLE scan list + connect flow.
class BleScanBottomSheet extends StatefulWidget {
  const BleScanBottomSheet({super.key});

  @override
  State<BleScanBottomSheet> createState() => _BleScanBottomSheetState();
}

class _BleScanBottomSheetState extends State<BleScanBottomSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Get.find<BleConnectionController>().onSheetOpened();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.72;

    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          height: maxH,
          decoration: const BoxDecoration(
            color: AppTheme.surfaceContainerLow,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 24,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 0, 0, bottom > 0 ? 8 : 16),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.onSurfaceVariant.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Obx(() {
                            final ble = Get.find<BleConnectionController>();
                            final scanning = ble.isScanning.value;
                            return Text(
                              scanning ? 'Scanning for devices…' : 'Nearby devices',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                            );
                          }),
                        ),
                        Obx(() {
                          final ble = Get.find<BleConnectionController>();
                          if (!ble.isScanning.value) return const SizedBox.shrink();
                          return const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Obx(() {
                      final ble = Get.find<BleConnectionController>();
                      final err = ble.scanError.value;
                      if (err != null && err.isNotEmpty) {
                        final needSettings = ble.blePermissionsNeedSettings.value;
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.info_outline, size: 40, color: AppTheme.error.withValues(alpha: 0.9)),
                                const SizedBox(height: 16),
                                Text(
                                  err,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.error),
                                ),
                                const SizedBox(height: 20),
                                if (needSettings) ...[
                                  FilledButton.icon(
                                    onPressed: () => ble.openBleAppSettings(),
                                    icon: const Icon(Icons.settings_outlined, size: 20),
                                    label: const Text('Open Settings'),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextButton(
                                  onPressed: ble.isConnecting.value ? null : () => ble.onSheetOpened(),
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final list = ble.devices;
                      final scanning = ble.isScanning.value;
                      if (list.isEmpty) {
                        return Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: scanning
                                ? Column(
                                    key: const ValueKey('loading'),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const CircularProgressIndicator(),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Looking for $kEsp32DeviceName…',
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                              color: AppTheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  )
                                : Padding(
                                    key: const ValueKey('empty'),
                                    padding: const EdgeInsets.all(24),
                                    child: Text(
                                      'No ESP32 device found.\nPower on the device and ensure it is advertising.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                            color: AppTheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final d = list[index];
                          return _BleDeviceTile(device: d);
                        },
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BleDeviceTile extends StatelessWidget {
  const _BleDeviceTile({required this.device});

  final BluetoothDevice device;

  @override
  Widget build(BuildContext context) {
    final ble = Get.find<BleConnectionController>();
    return Obx(() {
      final connecting = ble.isConnecting.value;
      final activeId = ble.connectingDeviceId.value;
      final rid = device.remoteId.str;
      final isThis = activeId == rid;
      final busy = connecting && isThis;
      final displayName =
          device.platformName.isNotEmpty ? device.platformName : kEsp32DeviceName;
      final rssi = ble.rssiByRemoteId[rid];

      return Material(
        color: AppTheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: connecting ? null : () => ble.connectTo(device),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  Icons.bluetooth,
                  color: busy ? AppTheme.tertiaryContainer : AppTheme.primary,
                  size: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rid,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (busy)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Connecting…',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.tertiaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  )
                else
                  Text(
                    rssi != null ? '$rssi dBm' : '—',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
