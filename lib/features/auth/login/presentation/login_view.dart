import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/stitch_primary_button.dart';
import '../login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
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
            Obx(
              () => Positioned.fill(
                child: IgnorePointer(
                  ignoring: !controller.isLoading.value,
                  child: ColoredBox(
                    color: controller.isLoading.value ? Colors.black54 : Colors.transparent,
                    child: controller.isLoading.value
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.primary,
                            ),
                          )
                        : const SizedBox.shrink(),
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceContainerHigh,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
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
                          Column(
                            children: [
                              Text(
                                'GUARDIAN',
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
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          'Your safety network is waiting for you.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontSize: 18,
                                height: 1.5,
                                color: AppTheme.onSurfaceVariant,
                              ),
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
                      SizedBox(
                        height: 64,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 104,
                              child: Container(
                                height: 64,
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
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
                                        controller.selectedCountry.value.code ?? LoginController.defaultCountryIso,
                                    onChanged: controller.onCountryChanged,
                                    // India (+91) first — matches default; full list still searchable.
                                    favorite: const [
                                      'IN',
                                      'US',
                                      'GB',
                                      'CA',
                                      'AU',
                                      'DE',
                                      'FR',
                                      'JP',
                                      'BR',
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
                                    dialogTextStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          color: AppTheme.onSurface,
                                        ),
                                    searchStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: AppTheme.onSurface,
                                        ),
                                    searchDecoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: AppTheme.surfaceContainerHigh,
                                      hintText: 'Search country or code',
                                      hintStyle: TextStyle(color: AppTheme.onSurfaceVariant.withValues(alpha: 0.7)),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    ),
                                    pickerStyle: PickerStyle.bottomSheet,
                                    backgroundColor: AppTheme.surfaceContainerLow,
                                    barrierColor: Colors.black54,
                                    dialogBackgroundColor: AppTheme.surfaceContainerLow,
                                    closeIcon: Icon(Icons.close, color: AppTheme.onSurfaceVariant),
                                    headerText: 'Country / region',
                                    headerTextStyle: Theme.of(context).textTheme.titleMedium!.copyWith(
                                          color: AppTheme.onSurface,
                                          fontWeight: FontWeight.w700,
                                        ),
                                    builder: (country) {
                                      final c = country ??
                                          CountryCode.fromCountryCode(LoginController.defaultCountryIso);
                                      // Picker does not bound width; flex children need a finite max width.
                                      return SizedBox(
                                        width: 100,
                                        child: Row(
                                          children: [
                                            Image.asset(
                                              c.flagUri!,
                                              package: 'country_code_picker',
                                              width: 20,
                                              height: 14,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const SizedBox(width: 20, height: 14),
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                c.dialCode ?? '',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                softWrap: false,
                                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppTheme.onSurface,
                                                    ),
                                              ),
                                            ),
                                            Icon(Icons.expand_more, size: 18, color: AppTheme.onSurfaceVariant),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.20)),
                                ),
                                alignment: Alignment.centerLeft,
                                child: TextField(
                                  keyboardType: TextInputType.phone,
                                  onChanged: controller.onPhoneChanged,
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.0,
                                      ),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText: '000 000 0000',
                                    hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 1.0,
                                          color: AppTheme.surfaceContainerHighest,
                                        ),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      Obx(
                        () => StitchPrimaryButton(
                          label: 'CONTINUE',
                          onPressed: controller.isLoading.value ? null : controller.onContinuePressed,
                          height: 64,
                          borderRadius: 12,
                          backgroundColor: AppTheme.primaryContainer,
                          trailingIcon: const Icon(Icons.arrow_forward, color: AppTheme.onPrimaryContainer),
                          labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: AppTheme.onPrimaryContainer,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.0,
                              ),
                        ),
                      ),
                      const SizedBox(height: 40),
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
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceContainerLow.withValues(alpha: 0.50),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppTheme.outlineVariant.withValues(alpha: 0.10)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.enhanced_encryption, size: 14, color: AppTheme.tertiary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'END-TO-END ENCRYPTED LOGIN',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 2.0,
                                          color: AppTheme.onSurfaceVariant.withValues(alpha: 0.60),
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

