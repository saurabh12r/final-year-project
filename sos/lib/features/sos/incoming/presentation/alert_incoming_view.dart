import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../alert_incoming_controller.dart';

class AlertIncomingView extends GetView<AlertIncomingController> {
  const AlertIncomingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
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
                    'https://lh3.googleusercontent.com/aida-public/AB6AXuD-SBqfq0vCqw_3Q8afsHmy_5sngqkE7EQ_orlrlZdkHPpTRsKSz_WZWjLjKeW4bh7mlPh9PqLT1lsQYz_o385USHNjk3wxxy7PJ481W9Iqctri6giHzVQ9xexZfyTCymscKXIQIqux8ka5CGwqr7DimzmjjrHPnyrLKahpI8WlNFZK0cJKLg1HYY_H2VfXJkOIVWQVlDH93jmibK8sdVanqIcrgc8DAnaw761oU6LCCGHLFrQX-tFCyiVqPnKyZAq6mXTDKHKP6p5Y',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Column(
                children: [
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
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.30)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          'https://lh3.googleusercontent.com/aida-public/AB6AXuBFb4RGHLWBARVUe5Z6uqSYb1RJu7p2HLSwtGxL1O4r5vpw--XWIQ8Cg5oElzlsA-GL_jq_1DiUoDGE_ZERFbs6IxUk7c8wmBVLZ0kY4b6vTI-d9XJ8RrQqZZAcq8Lz2b1WmFmyIx8-hTc0Dq9TWwax052B7oj5DMw2SBjt1fnPYg7HPsTZqS8cKOOowfd5BvWM3tKtQmDq6dysWOANQJNCB0fTe65vdpf_8BXS2GkxlCBOCyf6JfYLFVVVmWH2tqs9KESiJpPuE823',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 448),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainerLowest.withValues(alpha: 0.80),
                                  borderRadius: BorderRadius.circular(32),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.80),
                                      blurRadius: 60,
                                      offset: const Offset(0, 20),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(24),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 48,
                                            height: 48,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.20),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.emergency, size: 32, color: Colors.white),
                                          ),
                                          const SizedBox(height: 12),
                                          Obx(
                                                () => Text(
                                              '🚨 SOS ALERT: ${controller.senderHeadlineName.value} NEEDS HELP',
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: -0.2,
                                                height: 1.15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(alpha: 0.20),
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                                ),
                                                const SizedBox(width: 8),
                                                Obx(
                                                      () => Text(
                                                    'STATUS: ${controller.statusChipText.value}',
                                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w800,
                                                      letterSpacing: 3.2,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        children: [
                                          Container(
                                            height: 192,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                ColorFiltered(
                                                  colorFilter: const ColorFilter.matrix(<double>[
                                                    0.2126, 0.7152, 0.0722, 0, 0,
                                                    0.2126, 0.7152, 0.0722, 0, 0,
                                                    0.2126, 0.7152, 0.0722, 0, 0,
                                                    0, 0, 0, 1, 0,
                                                  ]),
                                                  child: Image.network(
                                                    'https://lh3.googleusercontent.com/aida-public/AB6AXuCft9QXpCUII_D7kHibxtfziYHdRc3cbBt52m58X7IPKzrqK29XgitAPTtIAMK_YaImKITUZeNUhaW_On6SGWBy8ouQG8MV57rm0AZdQnyvg_w0Dl-j7TVlWWPsVT_0UjXVLkIhI_t79QaKGJQQMVFGhABcsjwMBWaxGMFFFw-kAf8yn4jY_QE79A2kpuHB-sKb0HdTBScV2I3t3RbcMAdIoouWmry4nwotI6lrVYxoRO9dy3cWxXYcYMm4VXCdmYmWrDpcS9JWmNtH',
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                                Center(
                                                  child: Stack(
                                                    alignment: Alignment.center,
                                                    children: [
                                                      Container(
                                                        width: 56,
                                                        height: 56,
                                                        decoration: BoxDecoration(
                                                          color: AppTheme.primary.withValues(alpha: 0.30),
                                                          shape: BoxShape.circle,
                                                        ),
                                                      ),
                                                      const Icon(Icons.location_on, size: 40, color: AppTheme.primary),
                                                    ],
                                                  ),
                                                ),
                                                Positioned(
                                                  left: 16,
                                                  right: 16,
                                                  bottom: 16,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                                    decoration: BoxDecoration(
                                                      color: AppTheme.surfaceContainerHighest.withValues(alpha: 0.90),
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                                                    ),
                                                    child: Obx(
                                                          () => Row(
                                                        children: [
                                                          const Icon(Icons.directions_walk, color: AppTheme.secondary, size: 20),
                                                          const SizedBox(width: 8),
                                                          Flexible(
                                                            child: Text(
                                                              'Distance: ${controller.distanceLabel.value}',
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                                                            ),
                                                          ),
                                                          const Spacer(),
                                                          Container(width: 1, height: 16, color: AppTheme.outlineVariant.withValues(alpha: 0.50)),
                                                          const Spacer(),
                                                          const Icon(Icons.schedule, color: AppTheme.tertiary, size: 20),
                                                          const SizedBox(width: 8),
                                                          Flexible(
                                                            child: Text(
                                                              'ETA: ${controller.etaLabel.value}',
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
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
                                          const SizedBox(height: 24),
                                          Obx(
                                                () {
                                              final busy = controller.isProcessing.value ||
                                                  controller.hasResponded.value ||
                                                  controller.sosClosed.value;
                                              return SizedBox(
                                                height: 64,
                                                width: double.infinity,
                                                child: ElevatedButton(
                                                  onPressed: busy
                                                      ? null
                                                      : () {
                                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                                      controller.acceptSOS();
                                                    });
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppTheme.primaryContainer,
                                                    foregroundColor: AppTheme.onPrimaryContainer,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                                    elevation: 0,
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      const Icon(Icons.check_circle, color: AppTheme.onPrimaryContainer),
                                                      const SizedBox(width: 12),
                                                      Text(
                                                        'ACCEPT',
                                                        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 2.0),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          Obx(
                                                () {
                                              final busy = controller.isProcessing.value ||
                                                  controller.hasResponded.value ||
                                                  controller.sosClosed.value;
                                              return SizedBox(
                                                height: 56,
                                                width: double.infinity,
                                                child: ElevatedButton(
                                                  onPressed: busy
                                                      ? null
                                                      : () {
                                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                                      controller.rejectSOS();
                                                    });
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppTheme.surfaceContainerHigh,
                                                    foregroundColor: AppTheme.onSurface.withValues(alpha: 0.60),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                                    elevation: 0,
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Icon(Icons.cancel, color: AppTheme.onSurface.withValues(alpha: 0.60)),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'REJECT',
                                                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 2.0),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'DECLINING WILL RE-ROUTE THIS ALERT TO THE NEXT NEAREST GUARDIAN',
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 2.4,
                                              color: AppTheme.onSurfaceVariant.withValues(alpha: 0.40),
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainerLow.withValues(alpha: 0.60),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 44,
                                      height: 24,
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Positioned(
                                            left: 0,
                                            child: _MiniAvatar(
                                              url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuDE2VtjyI2lKs6PV_PEGTa8KenOuMngKOpsnToaqlW5qjrMNPqRyBAjzFsZ8w39bPyB9tkBFI3qrr7Gg7bMxnvujqcqpNBZdKvdmzP0cxMpaa6AcAmay09UIJLJlgpaMu96cJGp3YQhd0AyPCEluBti541a4Yy4jJ8cDgW0qTUK-bhQTRBeOYLPq7b3t4AuG5vaWkMnrqaihXT2B8e8wGJQcksoYazuTd7cKaKdRyzj_hPxBHdybv5et5nMKAIWC5R7dItwVRB11TKT',
                                            ),
                                          ),
                                          Positioned(
                                            left: 14,
                                            child: _MiniAvatar(
                                              url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuB7lDDXXXz8RGxHh8CSyMITWVoJ_xPrLd91Fw99Zx_-mxi6KwC8g04KQtpD6PZgmc9gLNF3WfZ4PRlPE7zg0uUiS7AGYVHcMOK0BCFW1QylLoyCfbUdP8bWYQCRNYP_dSx48w-L_iy7GoGY1dwWBYBANmCfJsaTGAm365UssrjnElXDMtKOfj3qQjavQueXTwfacyRd9YZrbpeCzPW2qPyDVZCBdM7_ewkkIUiDCi0CxlZy9Kq469KJpPC6a6h1lwg_W7K6FIJmssHc',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '2 OTHER GUARDIANS ARE CURRENTLY RESPONDING',
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                          color: AppTheme.onSurface.withValues(alpha: 0.70),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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

class _MiniAvatar extends StatelessWidget {
  const _MiniAvatar({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.backgroundDark),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.network(url, fit: BoxFit.cover),
    );
  }
}