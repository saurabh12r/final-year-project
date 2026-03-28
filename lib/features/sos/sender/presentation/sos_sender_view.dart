import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../sos_sender_controller.dart';

class SosSenderView extends GetView<SosSenderController> {
  const SosSenderView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background map
          Positioned.fill(
            child: ColorFiltered(
              colorFilter: const ColorFilter.matrix(<double>[
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0, 0, 0, 1, 0,
              ]),
              child: Opacity(
                opacity: 0.60,
                child: Image.network(
                  'https://lh3.googleusercontent.com/aida-public/AB6AXuCIUwKlUDRmwN7TtYOtuDu9xI7l0hc701POmW1XYDBY-ZrnIh2dpW2E9OCLM28WEx55bGGStl-wdDAIzqlXPlIdqGAC4R6fk0iP2DnseVbUBmh0ATIfg99NiURVxpmKSlZeVB5dnqcVKiOLlHjdS4yprnP5WtrDPnHcv4XfIPYo7KNz22Yp-dwoFWViNXeCz87DhMxqfSmb7BGUbwulZFat6ev7GfH2xwtxiz8gpf4mwTnWK3PSB9VCtIbH7XNw2nktjP9jFakdrgQ1',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // pulse marker
          Positioned.fill(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(seconds: 1),
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.20),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.50),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top bar
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  color: const Color(0xFF131313),
                  child: Row(
                    children: [
                      const Icon(Icons.security, color: AppTheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        'SOS IN PROGRESS',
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
                          border: Border.all(color: AppTheme.outlineVariant),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuD429ZDChna-rXDT5DnQdRElhLBoSg8RrD85axow8xFVLOnycX8aCcW62pQ2EmGpWD7JAJP6vMxeBsOL8dUx-YewknZn1LnQaeo04xs6tk_VitikJCN9fnkwOy_1lDw1on7E8JVSCqizVOZ-WMX0vW5-C0zRX_S5PtmHZ9PtT4I1Jl0g4gSYuTTvkrolXQuQEEiKU4Aoatm3sWVGzVn6pQh3xau0LuSTE_lIZwXBRrSDHXGYSF26O955kQuvlKeDYEc3jSgwyXUzQ8N',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 170),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Column(
                        children: [
                          // Banner
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryContainer.withValues(alpha: 0.20),
                                  blurRadius: 28,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.broadcast_on_home, size: 40, color: AppTheme.onPrimaryContainer),
                                const SizedBox(height: 8),
                                Obx(
                                  () => Text(
                                    controller.bannerTitle.value,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                          color: AppTheme.onPrimaryContainer,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 22,
                                          letterSpacing: -0.2,
                                          height: 1.05,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Obx(
                                  () => Text(
                                    controller.bannerSubtitle.value,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: AppTheme.onPrimaryContainer.withValues(alpha: 0.80),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 2.4,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Helpers list card
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerLow.withValues(alpha: 0.80),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'HELPERS RESPONDING',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 2.4,
                                                  color: AppTheme.primary,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Obx(
                                            () => Text(
                                              controller.helpersSectionSubtitle.value,
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    fontSize: 12,
                                                    color: AppTheme.onSurfaceVariant,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary.withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.20)),
                                      ),
                                      child: Text(
                                        'LIVE TRACKING',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: AppTheme.primary,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Obx(() {
                                  final status = controller.sosStatus.value;
                                  if (status == 'FAILED') {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Text(
                                        'No helpers were available this time. You can return home and try again when safe.',
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                              color: AppTheme.onSurfaceVariant,
                                              height: 1.4,
                                            ),
                                      ),
                                    );
                                  }
                                  final name = controller.primaryHelperName.value;
                                  if (name != null && name.isNotEmpty) {
                                    return _HelperRow(
                                      name: name,
                                      subtitle: controller.primaryHelperSubtitle.value ?? 'Responder',
                                      imageUrl: controller.primaryHelperImageUrl.value ??
                                          'https://lh3.googleusercontent.com/aida-public/AB6AXuD-C2aGAY6jaCh1Zt-RmRGviHM67zdTde3efxHppZb99pN81Mm_jSUEU3NFUvBPSPn__fOewnhTKmtB2Ir_1pRqUFPYTl4b5d1gYKnE2PCqaZ0eCjfh3CPZEfmeTI6GHaFuJR5O7AU3siDahl20uUjaylQXmoshXfnB_FsB_m6aSv9-lzoNCmvr_q0aTZMUcJf6FA_PZYDtTc9358IhaLoFP7FTZ6q4aRhNooIg6a_LRLEu-0colMingSNhS2lqsBjlr1riPlh4ETHR',
                                      trailing: Icons.directions_run,
                                    );
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Text(
                                      'Finding nearby helpers…',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: AppTheme.onSurfaceVariant,
                                          ),
                                    ),
                                  );
                                }),
                              ],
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
          // Bottom actions footer
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [AppTheme.backgroundDark, AppTheme.backgroundDark, Colors.transparent],
                ),
              ),
              child: Column(
                children: [
                  // Mark safe
                  SizedBox(
                    height: 80,
                    width: double.infinity,
                    child: Obx(
                      () => ElevatedButton(
                      onPressed: controller.isMarkSafeLoading.value ? null : controller.markSafe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.tertiary,
                        foregroundColor: const Color(0xFF002E69),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                        elevation: 0,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'MARK SAFE',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 3.0,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'End emergency and notify contacts',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF002E69).withValues(alpha: 0.70),
                                ),
                          ),
                        ],
                      ),
                    ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: Obx(
                      () => OutlinedButton(
                      onPressed: controller.canOpenChat ? controller.openChat : null,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                        backgroundColor: AppTheme.surfaceContainerHighest,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.forum, size: 16, color: AppTheme.onSurface),
                          const SizedBox(width: 8),
                          Text(
                            'CHAT',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0,
                                  color: AppTheme.onSurface,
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
          ),
        ],
      ),
    );
  }
}

class _HelperRow extends StatelessWidget {
  const _HelperRow({
    required this.name,
    required this.subtitle,
    required this.imageUrl,
    required this.trailing,
  });

  final String name;
  final String subtitle;
  final String imageUrl;
  final IconData trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(imageUrl, width: 48, height: 48, fit: BoxFit.cover),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppTheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          Icon(trailing, color: AppTheme.primary),
        ],
      ),
    );
  }
}

