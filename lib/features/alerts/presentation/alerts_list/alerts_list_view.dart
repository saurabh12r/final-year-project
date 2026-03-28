import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../routes/app_routes.dart';
import '../../alerts_controller.dart';

class AlertsListView extends GetView<AlertsController> {
  const AlertsListView({super.key});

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
                  color: const Color(0xFF1C1C1C),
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
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuAPBeyXU6-xd3xkpnmSMfYrKGvjfSwN8JCMlFL7UORfTZGBFDNCpX2p8xexIP5O3Ds20KstgG6DElBgBPbL8ipRVsTCcCF0MGCbd87du0cOQTdugpesU7kJENmcyrNfFmjdpupyP2_EiF6o6faKY1eBxBR_CX2d-dqRJXvHnnLeMNm6ILHa85lDBJgnxjlJgvEMsRWgUaWoCcTjBK1FTCNCHKDBAi-ksm76IiPr0RRZcUXbrnbfXD_84aHMOeyX7O8adG3Ksy4p7L_A',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Obx(
                    () {
                      final active = controller.activeSosUi.value;
                      final loading = controller.isLoadingHistory.value;
                      final items = controller.displayedAlerts;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
                        children: [
                          if (active != null) ...[
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 12))],
                              ),
                              child: Stack(
                                children: [
                                  Positioned(
                                    top: -8,
                                    right: -8,
                                    child: Icon(Icons.emergency_share, size: 96, color: Colors.white.withValues(alpha: 0.20)),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 12,
                                            height: 12,
                                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'ACTIVE SOS',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: AppTheme.onPrimaryContainer,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 3.2,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        active.status == 'SEARCHING'
                                            ? 'Searching for helpers…'
                                            : active.status == 'ACTIVE'
                                                ? 'Helper connected'
                                                : active.status,
                                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                              color: Colors.white,
                                              fontSize: 28,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: -0.2,
                                            ),
                                      ),
                                      if (active.subtitle != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          active.subtitle!,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                color: AppTheme.onPrimaryContainer.withValues(alpha: 0.80),
                                                fontWeight: FontWeight.w600,
                                                height: 1.45,
                                              ),
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          InkWell(
                                            onTap: controller.openActiveSosFlow,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                active.isSender ? 'OPEN SOS' : 'OPEN HELP',
                                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                      color: AppTheme.onPrimaryContainer,
                                                      fontWeight: FontWeight.w900,
                                                      letterSpacing: 1.2,
                                                    ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          InkWell(
                                            onTap: controller.openActiveSosFlow,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: 0.20),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                'VIEW STATUS',
                                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w900,
                                                      letterSpacing: 1.2,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => controller.setFilter(AlertsFilter.all),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: controller.filter.value == AlertsFilter.all
                                            ? AppTheme.surfaceContainerHighest
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'All Activity',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                color: controller.filter.value == AlertsFilter.all
                                                    ? AppTheme.primary
                                                    : AppTheme.onSurfaceVariant,
                                                fontWeight: controller.filter.value == AlertsFilter.all ? FontWeight.w800 : FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => controller.setFilter(AlertsFilter.sent),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: controller.filter.value == AlertsFilter.sent
                                            ? AppTheme.surfaceContainerHighest
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Sent',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                color: controller.filter.value == AlertsFilter.sent
                                                    ? AppTheme.primary
                                                    : AppTheme.onSurfaceVariant,
                                                fontWeight: controller.filter.value == AlertsFilter.sent ? FontWeight.w800 : FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => controller.setFilter(AlertsFilter.received),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: controller.filter.value == AlertsFilter.received
                                            ? AppTheme.surfaceContainerHighest
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Received',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                color: controller.filter.value == AlertsFilter.received
                                                    ? AppTheme.primary
                                                    : AppTheme.onSurfaceVariant,
                                                fontWeight: controller.filter.value == AlertsFilter.received ? FontWeight.w800 : FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'RECENT ACTIVITY',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 4.0,
                                    color: AppTheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (loading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'No SOS history yet',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant),
                                ),
                              ),
                            )
                          else
                            ...items.map((a) {
                              final sent = a.isSent;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: InkWell(
                                  onTap: () => controller.openDetail(a),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceContainerLowest,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.10)),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: (sent ? AppTheme.primaryContainer : AppTheme.secondaryContainer).withValues(alpha: 0.10),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            sent ? Icons.sos : Icons.notifications_active,
                                            size: 28,
                                            color: sent ? AppTheme.primaryContainer : AppTheme.secondaryContainer,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      sent ? 'SOS SENT' : 'SOS RECEIVED',
                                                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: sent ? AppTheme.surfaceContainer : AppTheme.secondaryContainer.withValues(alpha: 0.10),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      a.statusBadge,
                                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.w900,
                                                            letterSpacing: 2.0,
                                                            color: sent ? AppTheme.onSurfaceVariant : AppTheme.secondary,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                a.timeLabel,
                                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                a.subtitleLine,
                                                maxLines: 3,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                      fontSize: 12,
                                                      fontStyle: FontStyle.italic,
                                                      color: AppTheme.onSurfaceVariant,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(Icons.chevron_right, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.60)),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          const SizedBox(height: 24),
                          Center(
                            child: Column(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(color: AppTheme.surfaceContainerLow, shape: BoxShape.circle),
                                  child: const Icon(Icons.history, size: 36, color: AppTheme.surfaceContainerHighest),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: 220,
                                  child: Text(
                                    'History is cleared automatically every 90 days for your privacy.',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // bottom nav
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
                  _Nav(active: true, icon: Icons.history, label: 'Alerts', onTap: () {}),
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

