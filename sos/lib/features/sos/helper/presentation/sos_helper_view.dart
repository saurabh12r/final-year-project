import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../routes/app_routes.dart';
import '../sos_helper_controller.dart';

class SosHelperView extends GetView<SosHelperController> {
  const SosHelperView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // map bg
          Positioned.fill(
            child: Opacity(
              opacity: 0.40,
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0, 0, 0, 1, 0,
                ]),
                child: Image.network(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuAOWdcE_rY2HvInmcQNEBiUfcRpSDOpw_KPrhzTEwqbJBmDFNfiM-Yalt0C_6Dw6AR5Rc7QsvGcVJjgxTJqowITF8v67dk36rNKJD02zmG7FDmQqG4IbtCCuBKirbPyQr40w_0m22swaD2zTHU5U37K1XXq3stsYIKNEoFT1Ucjc4OOD_4kadJF4N128Vy4gqnCiXYdBNxN_U3h0-Gm-oYZP7IEhmgp8otG1s8PSw2VSkwKISJGy_gT2a6Y4Uk8Tf6ozMNPw0i3FuWl',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // top nav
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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: AppTheme.primary,
                            ),
                      ),
                      const Spacer(),
                      Obx(
                        () {
                          final url = controller.helperAvatarUrl.value;
                          return Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppTheme.primaryContainer, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: url != null && url.isNotEmpty
                                ? Image.network(
                                    url,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 22, color: AppTheme.onSurfaceVariant),
                                  )
                                : const Icon(Icons.person, size: 22, color: AppTheme.onSurfaceVariant),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 120),
                    child: Column(
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return Center(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xB3131313),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
                                      boxShadow: const [
                                        BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 12)),
                                      ],
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Obx(
                                            () => Text(
                                              controller.enRouteBannerText.value,
                                              maxLines: 4,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 1.0,
                                                    color: AppTheme.onSurface,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const Spacer(),
                        // bento
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoCol = constraints.maxWidth >= 520;
                            final target = _TargetInfoCard(controller: controller);
                            final chat = _ChatLinkCard(controller: controller);
                            final primary = _PrimaryMapCta(onTap: controller.openExternalMap);
                            final resolve = _ResolveButton(onTap: controller.markResolved);

                            return twoCol
                                ? Column(
                                    children: [
                                      Row(children: [Expanded(child: target), const SizedBox(width: 16), Expanded(child: chat)]),
                                      const SizedBox(height: 16),
                                      primary,
                                      const SizedBox(height: 12),
                                      resolve,
                                    ],
                                  )
                                : Column(
                                    children: [
                                      target,
                                      const SizedBox(height: 16),
                                      chat,
                                      const SizedBox(height: 16),
                                      primary,
                                      const SizedBox(height: 12),
                                      resolve,
                                    ],
                                  );
                          },
                        ),
                      ],
                    ),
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
                  _BottomNavItem(active: true, icon: Icons.home, label: 'Home', onTap: () => Get.offAllNamed('/dashboard')),
                  _BottomNavItem(active: false, icon: Icons.history, label: 'Alerts', onTap: () => Get.toNamed('/alerts')),
                  _BottomNavItem(active: false, icon: Icons.person, label: 'Profile', onTap: () => Get.offAllNamed(AppRoutes.profile)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetInfoCard extends StatelessWidget {
  const _TargetInfoCard({required this.controller});

  final SosHelperController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Obx(
                () {
                  final url = controller.senderPhotoUrl.value;
                  final name = controller.senderName.value;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: url != null && url.isNotEmpty
                        ? Image.network(
                            url,
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _SenderAvatarFallback(name: name),
                          )
                        : _SenderAvatarFallback(name: name),
                  );
                },
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                  child: const Icon(Icons.warning, size: 14, color: AppTheme.onPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(
                  () => Text(
                    controller.senderName.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 4),
                Obx(
                  () => Text(
                    controller.targetCardSubtitle.value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant, fontWeight: FontWeight.w600),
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

class _SenderAvatarFallback extends StatelessWidget {
  const _SenderAvatarFallback({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return Container(
      width: 64,
      height: 64,
      color: AppTheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppTheme.onSurface,
            ),
      ),
    );
  }
}

class _ChatLinkCard extends StatelessWidget {
  const _ChatLinkCard({required this.controller});

  final SosHelperController controller;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: controller.openChat,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.tertiaryContainer.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.forum, color: AppTheme.tertiary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OPEN GROUP CHAT',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                          color: AppTheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Obx(
                    () => Text(
                      controller.chatMembersLabel.value,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, color: AppTheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _PrimaryMapCta extends StatelessWidget {
  const _PrimaryMapCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 80,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.primary, AppTheme.primaryContainer],
          ),
          boxShadow: [
            BoxShadow(color: AppTheme.primaryContainer.withValues(alpha: 0.30), blurRadius: 40, offset: const Offset(0, 20)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.near_me, color: AppTheme.onPrimaryContainer, size: 24),
            const SizedBox(width: 12),
            Text(
              'OPEN EXTERNAL MAP',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.4,
                    fontSize: 18,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResolveButton extends StatelessWidget {
  const _ResolveButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.30)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 20, color: AppTheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Text(
              'MARK RESOLVED',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: AppTheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({required this.active, required this.icon, required this.label, required this.onTap});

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
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 2.0,
                color: color,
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

