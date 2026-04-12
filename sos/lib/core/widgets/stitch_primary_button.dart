import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StitchPrimaryButton extends StatelessWidget {
  const StitchPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.height = 64,
    this.borderRadius = 12,
    this.gradient,
    this.backgroundColor,
    this.shadowColor,
    this.trailingIcon,
    this.labelStyle,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? shadowColor;
  final Widget? trailingIcon;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppTheme.primaryContainer;
    final g = gradient;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: g == null ? bg : null,
          gradient: g,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: [
            BoxShadow(
              color: (shadowColor ?? const Color(0xFFFF5545)).withValues(alpha: 0.20),
              blurRadius: 40,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(borderRadius),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: labelStyle ??
                        Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppTheme.onPrimaryContainer,
                              letterSpacing: 2.0,
                              fontWeight: FontWeight.w800,
                            ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 12),
                    trailingIcon!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

