import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../settings_controller.dart';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: AppTheme.primary,
                            ),
                      ),
                      const Spacer(),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.30)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuA5wnTNApIXVJiCij85Q4i4EixNPL2gzIluPoDOnhd-uFjWJ1j7fFTKUKLjcGRlqahMpp8Q7m-8MYflpxftMvlw7PM70kLAjWktPoFnFJkRvIuvKCMyDgDrSJTRgKsnoag5uuLT4oBhhg8zHIIJXPg-LaxZZ7xqKUl5j1Mke1P3N-hEGOsuFgdt6qHmUeVnSf1uPRsnp-VJMT78QkQmxBMdQDybJ5XeP3bIwhvVuZTw04JNKGSDSPPwahmpaCygQ9Iodoex3YbzT9Sa',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 160),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 672),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Settings',
                            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.2,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'SYSTEM CONFIGURATION & PRIVACY',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 3.2,
                                  color: AppTheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'PERMISSIONS & CONNECTIVITY',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 3.2,
                                  color: AppTheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 12),
                          _ToggleCard(
                            iconBg: AppTheme.primary.withValues(alpha: 0.10),
                            icon: Icons.location_on,
                            iconColor: AppTheme.primary,
                            title: 'Location Access',
                            subtitle: "Set to 'Always' for emergency tracking",
                            pillText: 'Always',
                            pillColor: AppTheme.primary,
                            trackColor: AppTheme.primaryContainer,
                            enabled: true,
                            onTap: () => controller.locationSharingEnabled.toggle(),
                          ),
                          const SizedBox(height: 12),
                          _ToggleCard(
                            iconBg: AppTheme.secondary.withValues(alpha: 0.10),
                            icon: Icons.notifications,
                            iconColor: AppTheme.secondary,
                            title: 'Smart Alerts',
                            subtitle: 'Critical safety notifications',
                            pillText: 'On',
                            pillColor: AppTheme.secondary,
                            trackColor: AppTheme.secondaryContainer,
                            enabled: true,
                            onTap: () => controller.notificationsEnabled.toggle(),
                          ),
                          const SizedBox(height: 12),
                          _BleCard(),
                          const SizedBox(height: 32),
                          Text(
                            'LEGAL & RESOURCES',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 3.2,
                                  color: AppTheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.20), blurRadius: 24, offset: const Offset(0, 12))],
                            ),
                            child: Column(
                              children: const [
                                _LinkRow(icon: Icons.description, label: 'Privacy Policy'),
                                _Divider(),
                                _LinkRow(icon: Icons.gavel, label: 'Terms of Service'),
                                _Divider(),
                                _LinkRow(icon: Icons.help, label: 'Support Center', showDivider: false),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                          SizedBox(
                            height: 64,
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: controller.logout,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF93000A),
                                foregroundColor: const Color(0xFFFFDAD6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.logout),
                                  const SizedBox(width: 12),
                                  Text(
                                    'LOGOUT',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 3.2,
                                          color: const Color(0xFFFFDAD6),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Center(
                            child: Text(
                              'GUARDIAN v2.4.1 (STABLE BUILD)',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 4.0,
                                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.40),
                                  ),
                            ),
                          ),
                        ],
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
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.40), blurRadius: 40, offset: const Offset(0, -10))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Nav(active: false, icon: Icons.home, label: 'Home', onTap: () => Get.offAllNamed('/dashboard')),
                  _Nav(active: false, icon: Icons.history, label: 'Alerts', onTap: () => Get.offAllNamed('/alerts')),
                  _Nav(active: false, icon: Icons.person, label: 'Profile', onTap: () => Get.offAllNamed(AppRoutes.profile)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Nav extends StatelessWidget {
  const _Nav({required this.active, required this.icon, required this.label, required this.onTap});

  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final baseColor = const Color(0xFF353534).withValues(alpha: 0.60);
    final color = active ? Colors.white : baseColor;
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: 2.0, color: color),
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
                decoration: BoxDecoration(color: AppTheme.primaryContainer, borderRadius: BorderRadius.circular(16)),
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

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.iconBg,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.pillText,
    required this.pillColor,
    required this.trackColor,
    required this.enabled,
    required this.onTap,
  });

  final Color iconBg;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String pillText;
  final Color pillColor;
  final Color trackColor;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppTheme.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, color: AppTheme.onSurfaceVariant)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: pillColor.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(4)),
                  child: Text(
                    pillText,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w900, color: pillColor),
                  ),
                ),
                const SizedBox(height: 8),
                _PillSwitch(trackColor: trackColor, enabled: enabled),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PillSwitch extends StatelessWidget {
  const _PillSwitch({required this.trackColor, required this.enabled});

  final Color trackColor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 24,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: trackColor, borderRadius: BorderRadius.circular(999)),
      child: Align(
        alignment: enabled ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(width: 16, height: 16, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
      ),
    );
  }
}

class _BleCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: AppTheme.tertiaryContainer.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.bluetooth_connected, color: AppTheme.tertiaryContainer),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Guardian Device', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('External SOS button hardware', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, color: AppTheme.onSurfaceVariant)),
              ],
            ),
          ),
          Row(
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.tertiary, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(
                'CONNECTED',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.tertiary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: AppTheme.outlineVariant.withValues(alpha: 0.10));
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, this.showDivider = true});

  final IconData icon;
  final String label;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.onSurfaceVariant),
            const SizedBox(width: 16),
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600))),
            Icon(Icons.chevron_right, color: AppTheme.outline),
          ],
        ),
      ),
    );
  }
}

