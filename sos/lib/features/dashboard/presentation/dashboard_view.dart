import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/ble_connection_service.dart';
import '../../../core/theme/app_theme.dart';
import '../dashboard_controller.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // TopAppBar
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  color: const Color(0xFF131313),
                  child: Row(
                    children: [
                      const Icon(Icons.security, color: AppTheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        'SAHAYA-NET',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3.0,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 140),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 512),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            // ── BLE Connectivity bar ──────────────────────
                            _BleConnectivityBar(
                              onTapConnect: controller.openBleScanner,
                              onToggle: controller.toggleBle,
                            ),
                            const SizedBox(height: 20),
                            // SOS button section
                            SizedBox(
                              height: 420,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 256,
                                    height: 256,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Transform.scale(
                                          scale: 1.25,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryContainer.withValues(alpha: 0.20),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                        Transform.scale(
                                          scale: 1.50,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryContainer.withValues(alpha: 0.10),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                        _SosActivateButton(
                                          onTap: controller.startSosSender,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 48),
                                  SizedBox(
                                    width: 240,
                                    child: Text(
                                      'HOLD FOR 3 SECONDS TO TRIGGER SILENT ALARM',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 2.4,
                                            color: AppTheme.onSurfaceVariant,
                                            height: 1.4,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Emergency contact (first entry from Firestore `emergencyContacts`)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'EMERGENCY CONTACT',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 3.2,
                                          color: AppTheme.onSurface,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.contact_phone, size: 16, color: AppTheme.primary),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Obx(() {
                              final name = controller.emergencyContactName.value;
                              final phone = controller.emergencyContactPhone.value;
                              if ((name == null || name.isEmpty) && (phone == null || phone.isEmpty)) {
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceContainerHigh,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                  ),
                                  child: Text(
                                    'No emergency contact on file',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: AppTheme.onSurfaceVariant,
                                        ),
                                  ),
                                );
                              }
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundColor: AppTheme.primary.withValues(alpha: 0.20),
                                      child: Text(
                                        (name != null && name.isNotEmpty) ? name[0].toUpperCase() : '?',
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              color: AppTheme.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (name != null && name.isNotEmpty)
                                            Text(
                                              name,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          if (phone != null && phone.isNotEmpty) ...[
                                            if (name != null && name.isNotEmpty) const SizedBox(height: 4),
                                            Text(
                                              phone,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    color: AppTheme.onSurfaceVariant,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // BottomNavBar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              decoration: BoxDecoration(
                color: const Color(0xE6131313),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.40),
                    blurRadius: 40,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    active: true,
                    icon: Icons.home,
                    label: 'Home',
                    onTap: () {},
                  ),
                  _NavItem(
                    active: false,
                    icon: Icons.history,
                    label: 'Alerts',
                    onTap: controller.openAlerts,
                  ),
                  _NavItem(
                    active: false,
                    icon: Icons.person,
                    label: 'Profile',
                    onTap: controller.openProfile,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Large SOS circle: scale + gradient shift on press, spinner overlay when loading.
class _SosActivateButton extends StatefulWidget {
  const _SosActivateButton({required this.onTap});

  final Future<void> Function() onTap;

  @override
  State<_SosActivateButton> createState() => _SosActivateButtonState();
}

class _SosActivateButtonState extends State<_SosActivateButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _widgetMounted = false;

  late final AnimationController _pressCtrl;
  late final Animation<double> _scaleAnim;

  static const List<Color> _gradientIdle = [AppTheme.primary, AppTheme.primaryContainer];
  static const List<Color> _gradientPressed = [
    Color(0xFFFF8A7A),
    Color(0xFFB3150E),
  ];
  static const List<Color> _gradientLoading = [
    Color(0xFFFF6B5B),
    Color(0xFF8B0E09),
  ];

  @override
  void initState() {
    super.initState();
    _widgetMounted = true;
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _widgetMounted = false;
    _pressCtrl.dispose();
    super.dispose();
  }

  void _setPressed(bool v) {
    if (!_widgetMounted) return;
    if (_pressed == v) return;
    if (v) {
      _pressCtrl.forward();
    } else {
      _pressCtrl.reverse();
    }
    setState(() => _pressed = v);
  }

  Future<void> _handleTap() async {
    if (!_widgetMounted) return;
    await widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<DashboardController>();
    return Obx(() {
      final isLoading = ctrl.isCreatingSos.value;
      final colors = isLoading
          ? _gradientLoading
          : (_pressed ? _gradientPressed : _gradientIdle);
      final shadowColor = isLoading
          ? const Color(0xFF8B0E09)
          : _pressed
              ? const Color(0xFFB3150E)
              : AppTheme.primaryContainer;

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: isLoading ? null : (_) => _setPressed(true),
        onTapUp: isLoading ? null : (_) => _setPressed(false),
        onTapCancel: isLoading ? null : () => _setPressed(false),
        onTap: isLoading ? null : _handleTap,
        child: AnimatedBuilder(
          animation: _pressCtrl,
          builder: (context, child) {
            final scale = isLoading ? 0.96 : _scaleAnim.value;
            return Transform.scale(
              scale: scale,
              child: Container(
                width: 256,
                height: 256,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor.withValues(
                        alpha: isLoading ? 0.55 : (_pressed ? 0.45 : 0.30),
                      ),
                      blurRadius: isLoading ? 56 : (_pressed ? 48 : 60),
                      spreadRadius: isLoading ? 6 : (_pressed ? 4 : 10),
                    ),
                  ],
                ),
                child: child,
              ),
            );
          },
          child: isLoading
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 52,
                      height: 52,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'ACTIVATING…',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                            fontSize: 20,
                            height: 1.1,
                          ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.emergency_share,
                      size: 64,
                      color: _pressed ? const Color(0xFFFFECEB) : Colors.white,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'TAP TO ACTIVATE SOS',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: _pressed ? const Color(0xFFFFECEB) : Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                            fontSize: 22,
                            height: 1.1,
                          ),
                    ),
                  ],
                ),
        ),
      );
    });
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.active,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 22, color: active ? Colors.white : const Color(0xFF353534).withValues(alpha: 0.60)),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 2.0,
                color: active ? Colors.white : const Color(0xFF353534).withValues(alpha: 0.60),
              ),
        ),
      ],
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
        child: active
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Transform.scale(scale: 1.10, child: child),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: child,
              ),
      ),
    );
  }
}

// ─── BLE Connectivity Bar ──────────────────────────────────────────────────────

class _BleConnectivityBar extends StatelessWidget {
  const _BleConnectivityBar({
    required this.onTapConnect,
    required this.onToggle,
  });

  final VoidCallback onTapConnect;
  final void Function(bool) onToggle;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<BleConnectionService>()) {
      return const SizedBox.shrink();
    }

    final ble = Get.find<BleConnectionService>();

    return Obx(() {
      final enabled = ble.bleEnabled.value;
      final connected = ble.isConnected.value;
      final connecting = ble.isConnecting.value;
      final deviceName = ble.connectedDeviceName.value;

      // ── Disabled state ────────────────────────────────────────────────
      if (!enabled) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerLow.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.surfaceContainerHighest.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.bluetooth_disabled,
                color: AppTheme.onSurfaceVariant.withValues(alpha: 0.3),
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CONNECTIVITY',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.3),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'BLE DISABLED',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.4),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: false,
                  onChanged: onToggle,
                  activeColor: AppTheme.tertiaryContainer,
                  inactiveThumbColor: AppTheme.onSurfaceVariant.withValues(alpha: 0.4),
                  inactiveTrackColor: AppTheme.surfaceContainerHighest.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        );
      }

      // ── Enabled state — pick colours by connection status ─────────────
      final Color iconColor;
      final Color statusColor;
      final String statusLabel;
      final IconData btIcon;

      if (connected) {
        iconColor = AppTheme.tertiaryContainer;
        statusColor = AppTheme.tertiaryContainer;
        statusLabel = deviceName ?? kBleTargetName;
        btIcon = Icons.bluetooth_connected;
      } else if (connecting) {
        iconColor = AppTheme.secondary;
        statusColor = AppTheme.secondary;
        statusLabel = 'CONNECTING…';
        btIcon = Icons.bluetooth_searching;
      } else {
        iconColor = AppTheme.onSurfaceVariant.withValues(alpha: 0.5);
        statusColor = AppTheme.onSurfaceVariant.withValues(alpha: 0.7);
        statusLabel = 'DISCONNECTED';
        btIcon = Icons.bluetooth_disabled;
      }

      return GestureDetector(
        onTap: onTapConnect,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: connected
                  ? AppTheme.tertiaryContainer.withValues(alpha: 0.35)
                  : AppTheme.surfaceContainerHighest.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              // ── Bluetooth icon ────────────────────────────────────────
              SizedBox(
                width: 40,
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (connected)
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.tertiaryContainer.withValues(alpha: 0.12),
                        ),
                      ),
                    Icon(btIcon, color: iconColor, size: 22),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // ── Labels ────────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CONNECTIVITY',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.6,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                    ),
                  ],
                ),
              ),

              // ── Connect chip ──────────────────────────────────────────
              if (!connecting)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: connected
                        ? AppTheme.tertiaryContainer.withValues(alpha: 0.15)
                        : AppTheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: connected
                          ? AppTheme.tertiaryContainer.withValues(alpha: 0.4)
                          : AppTheme.surfaceContainerHighest,
                    ),
                  ),
                  child: Text(
                    connected ? 'MANAGE' : 'CONNECT',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: connected
                              ? AppTheme.tertiaryContainer
                              : AppTheme.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                  ),
                ),

              // ── Toggle ────────────────────────────────────────────────
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: true,
                  onChanged: onToggle,
                  activeColor: AppTheme.tertiaryContainer,
                  inactiveThumbColor: AppTheme.onSurfaceVariant.withValues(alpha: 0.4),
                  inactiveTrackColor: AppTheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
