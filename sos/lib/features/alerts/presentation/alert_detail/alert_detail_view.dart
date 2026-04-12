import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../routes/app_routes.dart';
import '../../alert_detail_controller.dart';

class AlertDetailView extends GetView<AlertDetailController> {
  const AlertDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                /// 🔹 TOP BAR
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  color: const Color(0xFF131313),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Get.back(),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.arrow_back, color: AppTheme.primary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ALERT HISTORY',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'SAHAYA-NET',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),

                /// 🔥 MAIN CONTENT
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (controller.loadError.value != null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(controller.loadError.value!),
                        ),
                      );
                    }

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
                      children: [
                        _MapHeroCard(controller: controller),
                        const SizedBox(height: 16),
                        _IncidentOverviewCard(controller: controller),
                        const SizedBox(height: 16),
                        _TimelineCard(controller: controller),
                        const SizedBox(height: 16),
                        _RespondentsCard(controller: controller),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),

          /// 🔹 BOTTOM NAV
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              decoration: const BoxDecoration(
                color: Color(0xE6131313),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Nav(
                    active: false,
                    icon: Icons.home,
                    label: 'Home',
                    onTap: () => Get.offAllNamed('/dashboard'),
                  ),
                  _Nav(
                    active: true,
                    icon: Icons.history,
                    label: 'Alerts',
                    onTap: () => Get.offAllNamed('/alerts'),
                  ),
                  _Nav(
                    active: false,
                    icon: Icons.person,
                    label: 'Profile',
                    onTap: () => Get.offAllNamed(AppRoutes.profile),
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

class _MapHeroCard extends StatelessWidget {
  const _MapHeroCard({required this.controller});

  final AlertDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 12))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.80,
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0, 0, 0, 1, 0,
                ]),
                child: Image.network(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuANz6QpUDI4aJBE2nUclKIBv5p8Kqwu3a7bsiSTPnk6re1qpfh5DERXOz-fx4WZoaqBhOyojJjuW7aksm9vrcb2fhHAuvPfRBYGRHkfk79j5S3XEyAkMyfMrusqmTlT1UfAvpxW1RjTSelAOVJg6msZLxKZ2TCydwFWiLaIA5vcQpb1v2mBf7EiVeuCrYOE-YrybvAcM8i1klE1R0lvQ-0hZwiYwzWQsZthaHaot3YE3t2-Jy7wgGhi83TO3_qx6WkWwpSDSaS-a6ds',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceContainerHighest.withValues(alpha: 0.60),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
              ),
              child: Row(
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(
                    'INCIDENT ZONE',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.4,
                          color: AppTheme.onSurface,
                        ),
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.location_on, size: 40, color: AppTheme.primary),
                        Positioned(
                          top: -44,
                          left: -52,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.50)),
                            ),
                            child: Obx(
                              () => Text(
                                controller.mapSenderLabel,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w800),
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
          Positioned(
            top: 120,
            left: 260,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.verified_user, size: 40, color: AppTheme.tertiary),
                Positioned(
                  top: -44,
                  left: -52,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppTheme.tertiary.withValues(alpha: 0.50)),
                    ),
                    child: Obx(
                      () => Text(
                        controller.mapHelperLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IncidentOverviewCard extends StatelessWidget {
  const _IncidentOverviewCard({required this.controller});

  final AlertDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status chip
          Obx(() => Text(controller.statusChipLabel,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.4,
              color: controller.statusIsFailed ? AppTheme.primary : AppTheme.tertiary,
            ),
          )),
          const SizedBox(height: 12),

          // Headline
          Obx(() => Text(controller.headline,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          )),
          const SizedBox(height: 16),

          // ── Incident Location row ─────────────────────────────────
          Obx(() {
            final ll = controller.incidentLatLng;
            final hasLoc = ll.lat != null && ll.lng != null;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.location_on, color: AppTheme.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'INCIDENT LOCATION',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.4,
                          color: AppTheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (!hasLoc)
                        Text(
                          'Location not available',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      else ...[
                        _LatLngRow(label: 'Lat', value: ll.lat!),
                        const SizedBox(height: 4),
                        _LatLngRow(label: 'Lng', value: ll.lng!),
                      ],
                    ],
                  ),
                ),
              ],
            );
          }),

          const SizedBox(height: 20),
          Container(height: 1, color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
          const SizedBox(height: 16),

          SizedBox(
            height: 56,
            width: double.infinity,
            child: Obx(
              () => ElevatedButton(
                onPressed: controller.canOpenChat ? controller.openChatFromDetail : null,
                child: const Text('VIEW ARCHIVED CHAT'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.controller});

  final AlertDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(
                'EVENT TIMELINE',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.4,
                      color: AppTheme.primary,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Stack(
            children: [
              Positioned(
                left: 11,
                top: 8,
                bottom: 8,
                child: Container(width: 1, color: AppTheme.outlineVariant.withValues(alpha: 0.30)),
              ),
              Obx(
                () => Column(
                  children: [
                    _TimelineRow(
                      dotColor: AppTheme.primary,
                      icon: Icons.sos,
                      title: 'SOS Sent',
                      subtitle: controller.timelineRequestedSubtitle,
                      iconColor: AppTheme.onPrimaryContainer,
                    ),
                    const SizedBox(height: 28),
                    _TimelineRow(
                      dotColor: AppTheme.tertiary,
                      icon: Icons.handshake,
                      title: 'Helper Accepted',
                      subtitle: controller.timelineAcceptedSubtitle,
                      iconColor: const Color(0xFF00285C),
                    ),
                    const SizedBox(height: 28),
                    _TimelineRow(
                      dotColor: AppTheme.surfaceContainerHighest,
                      icon: Icons.check_circle,
                      title: controller.statusIsFailed ? 'Closed' : 'Resolved',
                      subtitle: controller.timelineResolvedSubtitle,
                      iconColor: AppTheme.onSurfaceVariant,
                      faded: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.dotColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    this.faded = false,
  });

  final Color dotColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: faded ? 0.60 : 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            child: Icon(icon, size: 14, color: iconColor),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  subtitle.toUpperCase(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.6,
                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.60),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RespondentsCard extends StatelessWidget {
  const _RespondentsCard({required this.controller});

  final AlertDetailController controller;

  static const _placeholderAvatar =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuAP8OoujCAR9q_Zc3f4yyQuVwEhygym2AeIOVf5PTpcopJvCtUWQ1FikpN0yAqaiJLBgg7d2u94DOSuuzpRRzc8uYDfHMm7yrfZU9SYCPAA76-_5k9QinW_eV8pVnRLgE05EjimvrDMA_bf8cRXJqyNVdSEzEkhVvOzOosRG1jyaoQ4l18zQw0eNm5V1_-zoY8Dk6iTcx4idB5GXZyvQCo3vWX2Rv8a4MsK1LGR6-RExxqQavYrUJ3x7cS_eBpN9gE9YssGI7b36XCU';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.tertiary, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(
                'RESPONDENTS',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: AppTheme.tertiary),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Obx(
            () => _PersonRow(
              role: 'SENDER',
              roleColor: AppTheme.primary,
              name: controller.senderName.value ?? 'Sender',
              avatarUrl: _placeholderAvatar,
              borderColor: const Color(0x33FFB4AA),
              verifiedColor: AppTheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () {
              if (controller.hasHelper) {
                return _PersonRow(
                  role: 'GUARDIAN HELPER',
                  roleColor: AppTheme.tertiary,
                  name: controller.helperName.value ?? 'Helper',
                  avatarUrl:
                      'https://lh3.googleusercontent.com/aida-public/AB6AXuBGV0KeYjFFQWyrR_O7iHr2H6nlzboGlMEQT4M_jqnlJSsFyeHoD0mY15cTxaPbhqoME89b_Fpk-M5Cp-S1SfnSuEECCBQslJHLzKOW79ug8Qua3JBqdB0q49pwnRQ-ecWTM1UU9IQRFoNokJd1X29I3CcOeEYYJjuZmuY0wE2KKJDSZcYkXwxnYj5FAyHveP5RGpaRdQBXairp_OJShI4j1EBLXYGveEeFIRcoVa7J4tWW02IDUVj_W3ZKK2s4Tl2VybvwqbXcyobP',
                  borderColor: const Color(0x33ADC6FF),
                  verifiedColor: AppTheme.tertiary,
                  filledVerified: true,
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No helper responded',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Audio recording from this incident is stored for 30 days in encrypted cloud storage.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  fontStyle: FontStyle.italic,
                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.50),
                ),
          ),
        ],
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.role,
    required this.roleColor,
    required this.name,
    required this.avatarUrl,
    required this.borderColor,
    required this.verifiedColor,
    this.filledVerified = false,
  });

  final String role;
  final Color roleColor;
  final String name;
  final String avatarUrl;
  final Color borderColor;
  final Color verifiedColor;
  final bool filledVerified;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: borderColor, width: 2)),
            clipBehavior: Clip.antiAlias,
            child: Image.network(avatarUrl, fit: BoxFit.cover),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(role, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: roleColor)),
                const SizedBox(height: 2),
                Text(name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Icon(filledVerified ? Icons.verified : Icons.verified_outlined, color: verifiedColor),
        ],
      ),
    );
  }
}

class _LatLngRow extends StatelessWidget {
  const _LatLngRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppTheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              color: AppTheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppTheme.onSurface,
          ),
        ),
      ],
    );
  }
}
