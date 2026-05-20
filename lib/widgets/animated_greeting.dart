import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Time-based greeting with staggered entrance, ease-out-back motion,
/// and a slow premium gradient sweep on the name — home hero only.
class AnimatedGreeting extends StatefulWidget {
  const AnimatedGreeting({super.key, required this.name});

  final String name;

  @override
  State<AnimatedGreeting> createState() => _AnimatedGreetingState();
}

class _AnimatedGreetingState extends State<AnimatedGreeting>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _shimmer;
  late final AnimationController _float;

  late final Animation<double> _prefixOpacity;
  late final Animation<double> _prefixDy;
  late final Animation<double> _nameOpacity;
  late final Animation<double> _nameDy;
  late final Animation<double> _underlineWidth;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1280),
    );
    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    _prefixOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutCubic),
      ),
    );
    _prefixDy = Tween<double>(begin: 18, end: 0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.0, 0.52, curve: Curves.easeOutCubic),
      ),
    );
    _nameOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.28, 0.88, curve: Curves.easeOut),
      ),
    );
    _nameDy = Tween<double>(begin: 28, end: 0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.22, 1.0, curve: Curves.easeOutBack),
      ),
    );
    _underlineWidth = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _intro.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _shimmer.repeat();
        _float.repeat(reverse: true);
      }
    });
    _intro.forward();
  }

  @override
  void dispose() {
    _intro.dispose();
    _shimmer.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final prefix = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');

    final t = Theme.of(context).textTheme;
    final secondaryStyle = t.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: AppTheme.textSecondaryLight,
      height: 1.2,
    );
    final nameStyle = t.headlineSmall?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.6,
      height: 1.15,
      fontSize: (t.headlineSmall?.fontSize ?? 24) * 1.05,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _shimmer, _float]),
      builder: (context, _) {
        final nameText = widget.name.trim();
        final floatY = lerpDouble(0, -2.2, _float.value)!;
        final prefixStr = '$prefix, ';

        return Semantics(
          label: '$prefix, $nameText',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Opacity(
                opacity: _prefixOpacity.value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, _prefixDy.value),
                  child: Text(prefixStr, style: secondaryStyle),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, inner) {
                    final namePainter = TextPainter(
                      text: TextSpan(text: nameText, style: nameStyle),
                      textDirection: Directionality.of(context),
                      maxLines: 1,
                      ellipsis: '…',
                    )..layout(maxWidth: inner.maxWidth);
                    final underlineW =
                        namePainter.width *
                        _underlineWidth.value.clamp(0.0, 1.0);

                    return Opacity(
                      opacity: _nameOpacity.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, _nameDy.value + floatY),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _GradientName(
                              text: nameText,
                              baseStyle: nameStyle,
                              shimmer: _shimmer.value,
                            ),
                            const SizedBox(height: 10),
                            _AccentLine(width: underlineW),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Subtle moving gradient on the name (requires white text + srcIn shader).
class _GradientName extends StatelessWidget {
  const _GradientName({
    required this.text,
    required this.baseStyle,
    required this.shimmer,
  });

  final String text;
  final TextStyle? baseStyle;
  final double shimmer;

  @override
  Widget build(BuildContext context) {
    final t = shimmer;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: Alignment(-1.4 + 2.8 * t, -0.35),
          end: Alignment(-0.2 + 2.8 * t, 1.0),
          colors: const [
            Color(0xFF0F172A),
            Color(0xFF1D4ED8),
            Color(0xFF3B82F6),
            Color(0xFF0F172A),
          ],
          stops: const [0.0, 0.38, 0.62, 1.0],
        ).createShader(bounds);
      },
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.left,
        style: baseStyle?.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Thin brand accent under the name (explicit [width] avoids IntrinsicWidth + LayoutBuilder issues).
class _AccentLine extends StatelessWidget {
  const _AccentLine({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    if (width <= 0) return const SizedBox(height: 3);
    return Container(
      height: 3,
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          colors: [
            AppTheme.accent.withValues(alpha: 0.25),
            AppTheme.accent,
            AppTheme.accentDeep.withValues(alpha: 0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
