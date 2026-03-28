import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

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
                          border: Border.all(color: AppTheme.primaryContainer, width: 2),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuBHEYiqReUhDi11tJYkKVqWE7NC79bjYvb79AOk_zWqUAJX7Ut1D29FLlBSvkI1KO8bOTHBleNHUUB-yUUCNtiAHREwP9gMFvqkFYdZ94mK698q0H32co9cGr1JrzvWHx5ahFIX_mjgGbIzwF7i8Y4nR-8IloXGcM7Hvx5csCpEzbaZh6xFjFjZtV0PifZXxRkUDuGxSYRerB4d5gV3EFLEWnJwY6noPrtnSoYXQ3O7V_BjWt1zD2mV9g2IIcSN4CEZN6XVSWJc_fYs',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Obx(
                    () {
                      if (controller.isLoading.value && controller.userData.value == null) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 140),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 672),
                          child: Column(
                            children: [
                              // profile header
                              Column(
                                children: [
                                  Stack(
                                    children: [
                                      Container(
                                        width: 132,
                                        height: 132,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.20), width: 4),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(999),
                                          child: Image.network(
                                            'https://lh3.googleusercontent.com/aida-public/AB6AXuAXuwMIuhJYTCl0P9i0SI-jmNcfh_BhgWf-wCd8sZhqqRM2-9SudCHB3keIonqKPu_k1J_NLG20JBDei-5a0JYpbvoEOp0hsm3eTyt5oWKUvOd7nbXVAVEsfc78unX1n94d5EqUGGa6fUacO8NuKOLqqi1Y_lkP5vGLFRVgBGgK4p0gwLdKESesur9OO97m0lmqQQlN1fpiYJpC2UU8nl_C7Sp7el5G6cxMpuXMO7C9PE88cr4iOOMHbupyy5zmI1PO53AL-ckWZRFF',
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: InkWell(
                                          onTap: controller.openEditProfile,
                                          borderRadius: BorderRadius.circular(999),
                                          child: Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryContainer,
                                              borderRadius: BorderRadius.circular(999),
                                              boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 12, offset: Offset(0, 6))],
                                            ),
                                            child: const Icon(Icons.edit, size: 16, color: AppTheme.onPrimaryContainer),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    controller.displayName,
                                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Personal Profile',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.80),
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final twoCol = constraints.maxWidth >= 520;
                                  final phone = _InfoCard(
                                    tagColor: AppTheme.primary,
                                    tag: 'PRIMARY PHONE',
                                    value: controller.displayPhone,
                                  );
                                  final email = _InfoCard(
                                    tagColor: AppTheme.tertiary,
                                    tag: 'IDENTITY EMAIL',
                                    value: controller.displayEmail,
                                  );
                                  return twoCol
                                      ? Row(children: [Expanded(child: phone), const SizedBox(width: 16), Expanded(child: email)])
                                      : Column(children: [phone, const SizedBox(height: 16), email]);
                                },
                              ),
                              const SizedBox(height: 24),
                              // emergency contacts header
                              Row(
                                children: [
                                  Text('Emergency Contacts', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: controller.showAddEmergencyContactDialog,
                                    icon: const Icon(Icons.add_circle, color: AppTheme.primaryContainer),
                                    label: Text(
                                      'ADD NEW',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.primaryContainer, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ..._buildEmergencyContacts(controller),
                              const SizedBox(height: 24),
                              InkWell(
                                onTap: controller.logout,
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  height: 64,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0x1A93000A),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: const Color(0xFFFFB4AB).withValues(alpha: 0.20)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.logout, color: Color(0xFFFFB4AB)),
                                      const SizedBox(width: 12),
                                      Text(
                                        'SIGN OUT SYSTEM',
                                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFFFFB4AB), fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                  _Nav(active: false, icon: Icons.home, label: 'Home', onTap: () => Get.offAllNamed(AppRoutes.dashboard)),
                  _Nav(active: false, icon: Icons.history, label: 'Alerts', onTap: () => Get.offAllNamed(AppRoutes.alerts)),
                  _Nav(active: true, icon: Icons.person, label: 'Profile', onTap: () {}),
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.tagColor, required this.tag, required this.value});

  final Color tagColor;
  final String tag;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tag,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.2,
                  color: tagColor,
                ),
          ),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.borderColor,
    required this.iconBg,
    required this.icon,
    required this.iconColor,
    required this.name,
    required this.meta,
    required this.index,
    required this.controller,
  });

  final Color borderColor;
  final Color iconBg;
  final IconData icon;
  final Color iconColor;
  final String name;
  final String meta;
  final int index;
  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
        border: Border(left: BorderSide(color: borderColor, width: 4)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  meta.toUpperCase(),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.6,
                        color: AppTheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          IconButton(onPressed: () {}, icon: const Icon(Icons.call, color: AppTheme.onSurfaceVariant)),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppTheme.onSurfaceVariant),
            onSelected: (value) {
              if (controller.isSavingContacts.value) return;
              if (value == 'edit') controller.showEditEmergencyContactDialog(index);
              if (value == 'delete') controller.confirmDeleteEmergencyContact(index);
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
              PopupMenuItem<String>(value: 'delete', child: Text('Remove')),
            ],
          ),
        ],
      ),
    );
  }
}

List<Widget> _buildEmergencyContacts(ProfileController controller) {
  final rows = controller.emergencyContactRows;
  if (rows.isEmpty) return [];
  final out = <Widget>[];
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    final primary = i % 2 == 0;
    if (i > 0) out.add(const SizedBox(height: 12));
    out.add(
      _ContactCard(
        borderColor: primary ? AppTheme.primaryContainer : AppTheme.secondaryContainer,
        iconBg: primary ? AppTheme.primaryContainer.withValues(alpha: 0.10) : AppTheme.secondaryContainer.withValues(alpha: 0.10),
        icon: primary ? Icons.family_restroom : Icons.person,
        iconColor: primary ? AppTheme.primaryContainer : AppTheme.secondaryContainer,
        name: r['name'] ?? 'Contact',
        meta: r['meta'] ?? '',
        index: i,
        controller: controller,
      ),
    );
  }
  return out;
}
