import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Primary CTA — single accent fill (no gradient).
class AuroraGradientButton extends StatelessWidget {
  const AuroraGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  });

  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: disabled ? AppTheme.surfaceCard : AppTheme.accent,
            ),
            child: Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: disabled ? AppTheme.textSecondaryLight : Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
                child: Center(widthFactor: 1, heightFactor: 1, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
