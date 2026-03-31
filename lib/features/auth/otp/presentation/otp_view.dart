import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../auth_controller.dart';

class OtpView extends GetView<AuthController> {
  const OtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Background decorative icon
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
                      // Header badge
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

                      RichText(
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

                      const SizedBox(height: 48),

                      // ── OTP digit boxes ──────────────────────────────────
                      _OtpRow(controller: controller),

                      const SizedBox(height: 20),

                      // ── Timer + Resend row ───────────────────────────────
                      Obx(() {
                        final secs = controller.resendCountdown.value;
                        final canResend = controller.canResend.value;
                        final mm = (secs ~/ 60).toString().padLeft(2, '0');
                        final ss = (secs % 60).toString().padLeft(2, '0');

                        return Row(
                          children: [
                            // Timer
                            if (!canResend) ...[
                              Icon(
                                Icons.schedule,
                                size: 16,
                                color: AppTheme.secondaryContainer,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$mm:$ss',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: AppTheme.secondaryContainer,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                              ),
                            ],
                            const Spacer(),

                            // Resend button — bouncing on tap
                            _BouncingResendButton(
                              enabled: canResend,
                              onTap: controller.resendOtp,
                            ),
                          ],
                        );
                      }),

                      const SizedBox(height: 32),

                      // ── Verify button with in-button loader ───────────────
                      Obx(
                        () => SizedBox(
                          height: 56,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: controller.isLoading.value
                                ? null
                                : controller.submitOtp,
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
                                        'VERIFY',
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

                      const SizedBox(height: 24),

                      // ── Safety tip card ───────────────────────────────────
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
                              child: const Icon(
                                Icons.info_outline,
                                color: AppTheme.tertiary,
                                size: 20,
                              ),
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
                                          color:
                                              AppTheme.onSurfaceVariant.withValues(alpha: 0.80),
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

// ── OTP digit row ──────────────────────────────────────────────────────────────

class _OtpRow extends StatelessWidget {
  const _OtpRow({required this.controller});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (i) => _OtpBox(index: i, controller: controller)),
    );
  }
}

class _OtpBox extends StatefulWidget {
  const _OtpBox({required this.index, required this.controller});

  final int index;
  final AuthController controller;

  @override
  State<_OtpBox> createState() => _OtpBoxState();
}

class _OtpBoxState extends State<_OtpBox> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _scale;
  bool _isFocused = false;
  bool _mounted = false;

  @override
  void initState() {
    super.initState();
    _mounted = true;
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = CurvedAnimation(parent: _anim, curve: Curves.easeOut);

    widget.controller.otpFocusNodes[widget.index].addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _mounted = false;
    widget.controller.otpFocusNodes[widget.index].removeListener(_onFocusChange);
    _anim.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_mounted) return;
    final focused = widget.controller.otpFocusNodes[widget.index].hasFocus;
    if (focused != _isFocused) {
      setState(() => _isFocused = focused);
      if (focused) {
        _anim.forward();
      } else {
        _anim.reverse();
      }
    }
  }

  void _onDigitEntered(String v) {
    if (!_mounted) return;
    final digit = v.replaceAll(RegExp(r'\D'), '');
    if (digit.isEmpty) {
      widget.controller.setOtpDigit(widget.index, '');
      widget.controller.otpControllers[widget.index].clear();
      if (widget.index > 0) {
        widget.controller.otpFocusNodes[widget.index - 1].requestFocus();
      }
    } else {
      final last = digit.characters.last;
      widget.controller.setOtpDigit(widget.index, last);
      widget.controller.otpControllers[widget.index].text = last;
      widget.controller.otpControllers[widget.index].selection =
          TextSelection.collapsed(offset: 1);
      if (widget.index < 5) {
        widget.controller.otpFocusNodes[widget.index + 1].requestFocus();
      } else {
        widget.controller.otpFocusNodes[widget.index].unfocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 1.0, end: 1.08).animate(_scale),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 46,
        height: 58,
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _isFocused
                ? AppTheme.primary
                : AppTheme.outlineVariant.withValues(alpha: 0.25),
            width: _isFocused ? 2.0 : 1.0,
          ),
          boxShadow: _isFocused
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.20),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: TextField(
            controller: widget.controller.otpControllers[widget.index],
            focusNode: widget.controller.otpFocusNodes[widget.index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            maxLength: 1,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.onSurface,
                  height: 1.0,
                ),
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              focusedBorder: InputBorder.none,
              enabledBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 16),
              isDense: false,
              filled: false,
            ),
            onChanged: _onDigitEntered,
          ),
        ),
      ),
    );
  }
}

// ── Bouncing Resend Button ────────────────────────────────────────────────────

class _BouncingResendButton extends StatefulWidget {
  const _BouncingResendButton({required this.enabled, required this.onTap});

  final bool enabled;
  final Future<void> Function() onTap;

  @override
  State<_BouncingResendButton> createState() => _BouncingResendButtonState();
}

class _BouncingResendButtonState extends State<_BouncingResendButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _scale;
  bool _mounted = false;

  @override
  void initState() {
    super.initState();
    _mounted = true;
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = CurvedAnimation(parent: _anim, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _mounted = false;
    _anim.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (!widget.enabled || !_mounted) return;
    await _anim.forward();
    if (!_mounted) return;
    await _anim.reverse();
    if (!_mounted) return;
    await widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(
        scale: Tween<double>(begin: 1.0, end: 0.88).animate(_scale),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: widget.enabled
                ? AppTheme.primaryContainer.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'RESEND OTP',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: widget.enabled
                      ? AppTheme.primary
                      : AppTheme.onSurfaceVariant.withValues(alpha: 0.35),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
          ),
        ),
      ),
    );
  }
}
