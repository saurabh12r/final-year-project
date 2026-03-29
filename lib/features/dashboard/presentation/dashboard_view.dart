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
                        'GUARDIAN',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3.0,
                            ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: controller.openProfile,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppTheme.surfaceContainerHighest, width: 2),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.network(
                            'https://lh3.googleusercontent.com/aida-public/AB6AXuAF6FGjMdCcZfkNQm1pskBtpAQ5ulNju2AMcz_t5P_1_giIi_6bIXpsJ-js9BTwJPo1O5HtDsZ_BsVAdDomYI9dc0Msha1njQqMry94bNenymW2EpjHmTOZ3ftnvI8nYX0gj5EgCOX6BVaq5fyyrAWENpbnTdK9ZHzdm40rkMu40lFPxExiA-XfUY74RY3oNtQq628RaKtFI7XblckmrwL0oYFY7W6XMR847v1UTeXJn_LwCPY2NOWXDcRU2tdR7rqkC-Qdq-tTFIaf',
                            fit: BoxFit.cover,
                          ),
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

/// Large SOS circle: scale + gradient shift on press.
class _SosActivateButton extends StatefulWidget {
  const _SosActivateButton({required this.onTap});

  final Future<void> Function() onTap;

  @override
  State<_SosActivateButton> createState() => _SosActivateButtonState();
}

class _SosActivateButtonState extends State<_SosActivateButton> {
  bool _pressed = false;

  static const List<Color> _gradientIdle = [AppTheme.primary, AppTheme.primaryContainer];
  static const List<Color> _gradientPressed = [
    Color(0xFFFF8A7A),
    Color(0xFFB3150E),
  ];

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  Future<void> _handleTap() async {
    await widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: 256,
          height: 256,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _pressed ? _gradientPressed : _gradientIdle,
            ),
            boxShadow: [
              BoxShadow(
                color: (_pressed ? const Color(0xFFB3150E) : AppTheme.primaryContainer).withValues(
                  alpha: _pressed ? 0.45 : 0.30,
                ),
                blurRadius: _pressed ? 48 : 60,
                spreadRadius: _pressed ? 4 : 10,
              ),
            ],
          ),
          child: Column(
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
      ),
    );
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
  const _BleConnectivityBar({required this.onTapConnect});

  final VoidCallback onTapConnect;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<BleConnectionService>()) {
      return const SizedBox.shrink();
    }

    final ble = Get.find<BleConnectionService>();

    return Obx(() {
      final connected = ble.isConnected.value;
      final connecting = ble.isConnecting.value;
      final deviceName = ble.connectedDeviceName.value;

      final Color iconColor;
      final Color statusColor;
      final String statusLabel;
      final String buttonLabel;
      final IconData btIcon;

      if (connected) {
        iconColor = AppTheme.tertiaryContainer;
        statusColor = AppTheme.tertiaryContainer;
        statusLabel = deviceName ?? kBleTargetName;
        buttonLabel = 'MANAGE';
        btIcon = Icons.bluetooth_connected;
      } else if (connecting) {
        iconColor = AppTheme.secondary;
        statusColor = AppTheme.secondary;
        statusLabel = 'CONNECTING…';
        buttonLabel = 'CANCEL';
        btIcon = Icons.bluetooth_searching;
      } else {
        iconColor = AppTheme.onSurfaceVariant.withValues(alpha: 0.5);
        statusColor = AppTheme.onSurfaceVariant.withValues(alpha: 0.7);
        statusLabel = 'DISCONNECTED';
        buttonLabel = 'TAP TO CONNECT';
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
              // ── Bluetooth icon with optional pulse ring ────────────────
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

              // ── Action chip ───────────────────────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                  buttonLabel,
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
            ],
          ),
        ),
      );
    });
  }
}
