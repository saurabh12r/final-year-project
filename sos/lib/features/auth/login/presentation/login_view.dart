import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Background decorative blobs
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.20,
                  child: Stack(
                    children: [
                      Positioned(
                        top: -80,
                        right: -80,
                        child: Container(
                          width: 260,
                          height: 260,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryContainer.withValues(alpha: 0.20),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -60,
                        left: -60,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: AppTheme.tertiaryContainer.withValues(alpha: 0.10),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Main content
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo + title
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerHigh,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.outlineVariant.withValues(alpha: 0.20),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 24,
                                  offset: Offset(0, 12),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.security, size: 36, color: AppTheme.primary),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'SAHAYA-NET',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 4.0,
                                  color: AppTheme.primary,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'THE SILENT SENTINEL',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 14,
                                  letterSpacing: 3.2,
                                  color: AppTheme.onSurfaceVariant.withValues(alpha: 0.80),
                                ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 48),

                      Text(
                        'Welcome Back',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your safety network is waiting for you.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontSize: 18,
                              height: 1.5,
                              color: AppTheme.onSurfaceVariant,
                            ),
                      ),

                      const SizedBox(height: 32),

                      Text(
                        'PHONE NUMBER',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.4,
                              color: AppTheme.onSurfaceVariant,
                            ),
                      ),

                      const SizedBox(height: 16),

                      // ── Phone input row ──────────────────────────────────
                      SizedBox(
                        height: 56,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Country code picker
                            Container(
                              width: 116,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppTheme.outlineVariant.withValues(alpha: 0.20),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              alignment: Alignment.center,
                              child: Obx(
                                () => CountryCodePicker(
                                  key: ValueKey(
                                    controller.selectedCountry.value.code ??
                                        LoginController.defaultCountryIso,
                                  ),
                                  initialSelection:
                                      controller.selectedCountry.value.code ??
                                          LoginController.defaultCountryIso,
                                  onChanged: controller.onCountryChanged,
                                  favorite: const [
                                    'IN', 'US', 'GB', 'CA', 'AU', 'DE', 'FR', 'JP', 'BR',
                                  ],
                                  showCountryOnly: false,
                                  showOnlyCountryWhenClosed: false,
                                  alignLeft: true,
                                  showFlag: true,
                                  showDropDownButton: false,
                                  padding: EdgeInsets.zero,
                                  margin: EdgeInsets.zero,
                                  flagWidth: 20,
                                  textStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0,
                                        color: AppTheme.onSurface,
                                      ),
                                  dialogTextStyle:
                                      Theme.of(context).textTheme.bodyLarge?.copyWith(
                                            color: AppTheme.onSurface,
                                          ),
                                  searchStyle:
                                      Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: AppTheme.onSurface,
                                          ),
                                  searchDecoration: InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: AppTheme.surfaceContainerHigh,
                                    hintText: 'Search country or code',
                                    hintStyle: TextStyle(
                                      color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7),
                                    ),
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
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                  pickerStyle: PickerStyle.bottomSheet,
                                  backgroundColor: AppTheme.surfaceContainerLow,
                                  barrierColor: Colors.black54,
                                  dialogBackgroundColor: AppTheme.surfaceContainerLow,
                                  closeIcon:
                                      Icon(Icons.close, color: AppTheme.onSurfaceVariant),
                                  headerText: 'Country / region',
                                  headerTextStyle:
                                      Theme.of(context).textTheme.titleMedium!.copyWith(
                                            color: AppTheme.onSurface,
                                            fontWeight: FontWeight.w700,
                                          ),
                                  builder: (country) {
                                    final c = country ??
                                        CountryCode.fromCountryCode(
                                          LoginController.defaultCountryIso,
                                        );
                                    return Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          c.flagUri!,
                                          package: 'country_code_picker',
                                          width: 22,
                                          height: 15,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const SizedBox(width: 22, height: 15),
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            c.dialCode ?? '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.onSurface,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(
                                          Icons.expand_more,
                                          size: 16,
                                          color: AppTheme.onSurfaceVariant,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(width: 10),

                            // Phone number text field — fills remaining space
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.outlineVariant.withValues(alpha: 0.20),
                                  ),
                                ),
                                alignment: Alignment.centerLeft,
                                child: TextField(
                                  keyboardType: TextInputType.phone,
                                  onChanged: controller.onPhoneChanged,
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.0,
                                      ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    hintText: '000 000 0000',
                                    hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 1.0,
                                          color: AppTheme.surfaceContainerHighest,
                                        ),
                                    contentPadding:
                                        const EdgeInsets.symmetric(horizontal: 16),
                                    isCollapsed: true,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // ── Continue button with in-button loader ────────────
                      Obx(
                        () => SizedBox(
                          height: 56,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: controller.isLoading.value
                                ? null
                                : controller.onContinuePressed,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryContainer,
                              disabledBackgroundColor:
                                  AppTheme.primaryContainer.withValues(alpha: 0.70),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: controller.isLoading.value
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppTheme.onPrimaryContainer,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'CONTINUE',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(
                                              color: AppTheme.onPrimaryContainer,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 2.0,
                                            ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward,
                                        color: AppTheme.onPrimaryContainer,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 40),

                      // ── Bottom links ─────────────────────────────────────
                      Center(
                        child: Column(
                          children: [
                            TextButton(
                              onPressed: controller.toSignup,
                              child: Text(
                                'New here? Create account',
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: AppTheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    AppTheme.surfaceContainerLow.withValues(alpha: 0.50),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppTheme.outlineVariant.withValues(alpha: 0.10),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.enhanced_encryption,
                                    size: 14,
                                    color: AppTheme.tertiary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'END-TO-END ENCRYPTED LOGIN',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 2.0,
                                          color: AppTheme.onSurfaceVariant
                                              .withValues(alpha: 0.60),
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
