import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/stitch_primary_button.dart';
import '../signup_controller.dart';

class SignupView extends GetView<SignupController> {
  const SignupView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              color: const Color(0xFF131313),
              child: Row(
                children: [
                  const Icon(Icons.security, color: AppTheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'SAHAYA-NET',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.0,
                        ),
                  ),
                  const Spacer(),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.login, size: 14, color: AppTheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 448),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'JOIN THE ',
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                        ),
                        Text(
                          'SAFETY NETWORK',
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: AppTheme.primary,
                              ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 404,
                          child: Text(
                            'Establish your digital sanctuary. Your data is encrypted and used only to ensure your immediate protection.',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  height: 1.5,
                                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.80),
                                ),
                          ),
                        ),
                        const SizedBox(height: 48),
                        Row(
                          children: [
                            Text(
                              'IDENTITY DETAILS',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2.0,
                                    color: AppTheme.tertiary.withValues(alpha: 0.60),
                                  ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(height: 1, color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _LabeledIconField(
                          label: 'FULL NAME',
                          icon: Icons.person,
                          hint: 'Sarah Jenkins',
                          onChanged: (v) => controller.name.value = v,
                          background: AppTheme.surfaceContainerLowest,
                        ),
                        const SizedBox(height: 20),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoCol = constraints.maxWidth >= 448;
                            final emailField = _LabeledIconField(
                              label: 'EMAIL ADDRESS',
                              icon: Icons.mail,
                              hint: 'sarah@example.com',
                              keyboardType: TextInputType.emailAddress,
                              onChanged: (v) => controller.email.value = v,
                              background: AppTheme.surfaceContainerLowest,
                            );
                            final phoneField = _LabeledIconField(
                              label: 'PHONE NUMBER',
                              icon: Icons.call,
                              hint: '+1 (555) 000-0000',
                              keyboardType: TextInputType.phone,
                              onChanged: (v) => controller.phone.value = v,
                              background: AppTheme.surfaceContainerLowest,
                            );

                            // Expanded must not be used inside a Column that is in a ScrollView
                            // (unbounded height). Use Expanded only in the Row (wide) layout.
                            if (twoCol) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: emailField),
                                  const SizedBox(width: 20),
                                  Expanded(child: phoneField),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                emailField,
                                const SizedBox(height: 20),
                                phoneField,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 40),
                        Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.10)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.favorite, size: 16, color: AppTheme.secondary),
                                      const SizedBox(width: 12),
                                      Text(
                                        'PRIMARY GUARDIAN',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              fontSize: 10,
                                              letterSpacing: 2.0,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.secondary.withValues(alpha: 0.80),
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  _LabeledIconField(
                                    label: 'GUARDIAN NAME',
                                    icon: Icons.support_agent,
                                    hint: "Contact's Name",
                                    onChanged: (v) => controller.guardianName.value = v,
                                    background: AppTheme.surfaceContainer,
                                  ),
                                  const SizedBox(height: 20),
                                  _LabeledIconField(
                                    label: 'GUARDIAN PHONE',
                                    icon: Icons.contact_phone,
                                    hint: 'Emergency Phone',
                                    keyboardType: TextInputType.phone,
                                    onChanged: (v) => controller.guardianPhone.value = v,
                                    background: AppTheme.surfaceContainer,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    '* This person will be notified immediately when an SOS is triggered.',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 10,
                                          height: 1.2,
                                          fontStyle: FontStyle.italic,
                                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.50),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              top: -32,
                              right: -32,
                              child: IgnorePointer(
                                child: Container(
                                  width: 128,
                                  height: 128,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryContainer.withValues(alpha: 0.05),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Obx(
                          () => StitchPrimaryButton(
                            label: 'CREATE ACCOUNT',
                            onPressed: controller.isLoading.value ? null : controller.onSignupPressed,
                            height: 64,
                            borderRadius: 24,
                            gradient: const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [AppTheme.primaryContainer, AppTheme.inversePrimary],
                            ),
                            trailingIcon: const Icon(Icons.arrow_forward, color: AppTheme.onPrimaryContainer),
                            labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.onPrimaryContainer,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 3.2,
                                ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'PRIVACY POLICY',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 2.4,
                                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.40),
                                  ),
                            ),
                            const SizedBox(width: 16),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppTheme.outlineVariant.withValues(alpha: 0.40),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              'TERMS OF SERVICE',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 2.4,
                                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.40),
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _LabeledIconField extends StatelessWidget {
  const _LabeledIconField({
    required this.label,
    required this.icon,
    required this.hint,
    this.keyboardType,
    this.onChanged,
    required this.background,
  });

  final String label;
  final IconData icon;
  final String hint;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 2.0,
                  color: AppTheme.onSurfaceVariant,
                ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 56,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(icon, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.40)),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  keyboardType: keyboardType,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.30),
                        ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }
}

