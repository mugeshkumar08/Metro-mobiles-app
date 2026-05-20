import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Frosted glass panel — blurs the gradient canvas behind it.
///
/// Set [glass] to false for a solid white card (e.g. high-contrast snapshots).
class PremiumSurface extends StatelessWidget {
  const PremiumSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 16,
    this.elevated = true,
    this.glass = true,
    this.blurSigma,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool elevated;

  /// When true (light mode), uses backdrop blur + translucent fill.
  final bool glass;

  /// Override default [AppTheme.glassBlurSigma] for stronger/softer frost.
  final double? blurSigma;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final innerRadius = radius > 1 ? radius - 1 : radius;

    if (!light) {
      return _solidDark(innerRadius);
    }
    if (!glass) {
      return _solidLight(innerRadius);
    }

    final sigma = blurSigma ?? AppTheme.glassBlurSigma;
    return ClipRRect(
      borderRadius: BorderRadius.circular(innerRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(innerRadius),
            border: Border.all(color: AppTheme.cardBorderLite, width: 1),
            color: AppTheme.glassFill,
            boxShadow: elevated
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 22,
                      offset: const Offset(0, 6),
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }

  Widget _solidLight(double innerRadius) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(innerRadius),
        border: Border.all(color: AppTheme.cardBorderLite, width: 1),
        color: AppTheme.card,
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.045),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }

  Widget _solidDark(double innerRadius) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(innerRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1,
        ),
        color: AppTheme.surfaceInner,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Shell chrome: rounded frosted panel (nav rail, floating dock, etc.).
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    required this.borderRadius,
    this.padding = EdgeInsets.zero,
    this.border,
    this.elevated = true,
    this.blurSigma,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final BoxBorder? border;
  final bool elevated;
  final double? blurSigma;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    if (!light) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border:
              border ??
              Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
          color: AppTheme.surfaceInner,
        ),
        child: child,
      );
    }

    final sigma = blurSigma ?? AppTheme.glassBlurSigma;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border:
                border ?? Border.all(color: AppTheme.cardBorderLite, width: 1),
            color: AppTheme.glassFill,
            boxShadow: elevated
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: AppTheme.accent.withValues(alpha: 0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Edge-to-edge frosted strip (e.g. top bar) — child supplies layout + padding.
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.child, this.sigma});

  final Widget child;
  final double? sigma;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) {
      return child;
    }
    final s = sigma ?? (AppTheme.glassBlurSigma * 0.75);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: s, sigmaY: s),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.glassFill,
            border: Border(
              bottom: BorderSide(color: AppTheme.cardBorderLite, width: 1),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class GradientAccentText extends StatelessWidget {
  const GradientAccentText({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base =
        style ??
        Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        );
    return Text(text, style: base?.copyWith(color: AppTheme.accentDeep));
  }
}

class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.accentColor = AppTheme.accent,
    this.subtitle,
    this.onTap, // Added
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final String? subtitle;
  final VoidCallback? onTap; // Added

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final wellBg = AppTheme.kpiIconFill(accentColor);
    final wellBorder = AppTheme.kpiIconBorder(accentColor);

    final Widget tileContent = Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: wellBorder),
              color: wellBg,
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelSmall?.copyWith(
                          color: AppTheme.textSecondaryLight,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (onTap != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_rounded,
                        size: 14,
                        color: AppTheme.textSecondaryLight.withValues(alpha: 0.5),
                      ),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelSmall?.copyWith(
                      color: AppTheme.textSecondaryLight.withValues(
                        alpha: 0.92,
                      ),
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: cs.onSurface,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );

    return PremiumSurface(
      padding: EdgeInsets.zero,
      radius: 16,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(15),
              splashColor: accentColor.withValues(alpha: 0.1),
              highlightColor: accentColor.withValues(alpha: 0.05),
              child: tileContent,
            )
          : tileContent,
    );
  }
}
