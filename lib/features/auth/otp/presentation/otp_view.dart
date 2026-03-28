import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/stitch_primary_button.dart';
import '../../auth_controller.dart';

class OtpView extends GetView<AuthController> {
  const OtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Icon(
                    Icons.gpp_maybe_outlined,
                    size: 180,
                    color: AppTheme.onSurface.withValues(alpha: 0.05),
                  ),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline, size: 14, color: AppTheme.tertiary),
                          const SizedBox(width: 8),
                          Text(
                            'SECURE VERIFICATION',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.tertiary,
                                  fontSize: 12,
                                  letterSpacing: 2.4,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Verify Phone',
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              height: 1.0,
                            ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 280,
                        child: RichText(
                          text: TextSpan(
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontSize: 16,
                                  height: 1.5,
                                  color: AppTheme.onSurfaceVariant,
                                ),
                            children: [
                              const TextSpan(text: 'Enter the 6-digit code sent to '),
                              TextSpan(
                                text: controller.phoneDisplay,
                                style: const TextStyle(
                                  color: AppTheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 48),
                      _OtpRow(controller: controller),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Row(
                            children: [
                              Icon(Icons.schedule, size: 18, color: AppTheme.secondaryContainer),
                              const SizedBox(width: 8),
                              Text(
                                '00:45',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: AppTheme.secondaryContainer,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {},
                            child: Text(
                              'RESEND OTP',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.onSurfaceVariant,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2.0,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Obx(
                        () => StitchPrimaryButton(
                          label: 'VERIFY',
                          onPressed: controller.isLoading.value ? null : controller.submitOtp,
                          height: 64,
                          borderRadius: 12,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppTheme.primary, AppTheme.primaryContainer],
                          ),
                          trailingIcon: const Icon(Icons.arrow_forward, color: AppTheme.onPrimaryContainer),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.info_outline, color: AppTheme.tertiary, size: 20),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SAFETY TIP',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 12,
                                          letterSpacing: 2.0,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Verification ensures your emergency contacts can reach you immediately during an alert.',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontSize: 14,
                                          height: 1.25,
                                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.80),
                                        ),
                                  ),
                                ],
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
          ],
        ),
      ),
    );
  }
}

class _OtpRow extends StatelessWidget {
  const _OtpRow({required this.controller});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (i) {
        return SizedBox(
          width: 48,
          height: 64,
          child: TextField(
            focusNode: controller.otpFocusNodes[i],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 1,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: AppTheme.surfaceContainerLowest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) {
              controller.setOtpDigit(i, v);
              if (v.isNotEmpty && i < 5) {
                controller.otpFocusNodes[i + 1].requestFocus();
              }
              if (v.isEmpty && i > 0) {
                controller.otpFocusNodes[i - 1].requestFocus();
              }
            },
          ),
        );
      }),
    );
  }
}

