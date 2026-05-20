import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_branding.dart';
import '../services/auth_service.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../widgets/luxe_background.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: AuthService.demoEmail);
  final _password = TextEditingController(text: AuthService.demoPassword);
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = await context.read<AuthService>().login(
      _email.text,
      _password.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      setState(() => _error = 'Invalid email or password.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 780;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _LoginAmbientBackdrop(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 36 : 20,
                    vertical: wide ? 32 : 16,
                  ),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 11,
                              child: RefreshIndicator(
                                onRefresh: () =>
                                    context.read<ShopStore>().reload(),
                                child: SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _LoginBrandHero(compact: false),
                                ),
                              ),
                            ),
                            const SizedBox(width: 32),
                            Expanded(
                              flex: 10,
                              child: RefreshIndicator(
                                onRefresh: () =>
                                    context.read<ShopStore>().reload(),
                                child: SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Align(
                                    alignment: Alignment.topCenter,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 440,
                                      ),
                                      child: _LoginGlassPanel(
                                        formKey: _formKey,
                                        email: _email,
                                        password: _password,
                                        error: _error,
                                        busy: _busy,
                                        onSubmit: _submit,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : RefreshIndicator(
                          onRefresh: () => context.read<ShopStore>().reload(),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: Column(
                              children: [
                                _LoginBrandHero(compact: true),
                                const SizedBox(height: 24),
                                _LoginGlassPanel(
                                  formKey: _formKey,
                                  email: _email,
                                  password: _password,
                                  error: _error,
                                  busy: _busy,
                                  onSubmit: _submit,
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft mesh background — replaces flat canvas for this screen only.
class _LoginAmbientBackdrop extends StatelessWidget {
  const _LoginAmbientBackdrop();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) {
      return const LuxeBackground(child: SizedBox.expand());
    }
    final mq = MediaQuery.sizeOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEEF2FF), Color(0xFFF8FAFC), Color(0xFFF1F5F9)],
              stops: [0.0, 0.42, 1.0],
            ),
          ),
        ),
        Positioned(
          top: -100,
          right: -80,
          child: _glowBlob(320, AppTheme.accent.withValues(alpha: 0.22)),
        ),
        Positioned(
          bottom: 40,
          left: -100,
          child: _glowBlob(
            280,
            const Color(0xFF1E3A8A).withValues(alpha: 0.12),
          ),
        ),
        Positioned(
          top: mq.height * 0.35,
          left: mq.width * 0.15,
          child: _glowBlob(140, AppTheme.accent.withValues(alpha: 0.06)),
        ),
      ],
    );
  }

  static Widget _glowBlob(double d, Color center) {
    return IgnorePointer(
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [center, Colors.transparent],
            stops: const [0.0, 0.72],
          ),
        ),
      ),
    );
  }
}

class _LoginGlassPanel extends StatelessWidget {
  const _LoginGlassPanel({
    required this.formKey,
    required this.email,
    required this.password,
    required this.error,
    required this.busy,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final TextEditingController password;
  final String? error;
  final bool busy;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final inputTheme = InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1A1D24) : AppTheme.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: AppTheme.border.withValues(alpha: dark ? 0.5 : 1),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppTheme.accent, width: 1.5),
      ),
      labelStyle: t.bodyMedium?.copyWith(
        color: AppTheme.textSecondaryLight,
        fontWeight: FontWeight.w600,
      ),
    );

    final panel = ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: dark ? 8 : AppTheme.glassBlurSigma,
          sigmaY: dark ? 8 : AppTheme.glassBlurSigma,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 30),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: dark
                ? const Color(0xFF151820).withValues(alpha: 0.92)
                : AppTheme.glassFill,
            border: Border.all(
              width: 1,
              color: dark
                  ? Colors.white.withValues(alpha: 0.12)
                  : AppTheme.cardBorderLite,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.35 : 0.06),
                blurRadius: 40,
                offset: const Offset(0, 24),
              ),
              BoxShadow(
                color: AppTheme.accent.withValues(alpha: 0.07),
                blurRadius: 32,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Theme(
            data: Theme.of(context).copyWith(inputDecorationTheme: inputTheme),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.accent.withValues(alpha: 0.15),
                              AppTheme.accentDeep.withValues(alpha: 0.08),
                            ],
                          ),
                          border: Border.all(
                            color: AppTheme.accent.withValues(alpha: 0.2),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            kAppLogoAsset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.verified_user_rounded,
                              color: AppTheme.accentDeep,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Secure sign-in',
                              style: t.labelLarge?.copyWith(
                                color: AppTheme.accentDeep,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Encrypted session · demo credentials below',
                              style: t.bodySmall?.copyWith(
                                color: AppTheme.textSecondaryLight,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Welcome back',
                    style: t.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.9,
                      color: AppTheme.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Access your workspace — sales, service routes, and today-first history.',
                    style: t.bodyLarge?.copyWith(
                      color: AppTheme.textSecondaryLight,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 26),
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.username],
                    decoration: const InputDecoration(
                      labelText: 'Work email',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter your email';
                      }
                      if (!v.contains('@')) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.key_rounded),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter your password';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.brandTint,
                          AppTheme.accent.withValues(alpha: 0.06),
                        ],
                      ),
                      border: Border.all(
                        color: AppTheme.cardBorderLite,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.workspace_premium_rounded,
                          color: AppTheme.accentDeep,
                          size: 22,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Demo access',
                                style: t.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimaryLight,
                                ),
                              ),
                              const SizedBox(height: 6),
                              SelectableText(
                                '${AuthService.demoEmail}\n${AuthService.demoPassword}',
                                style: t.bodySmall?.copyWith(
                                  color: AppTheme.textPrimaryLight,
                                  height: 1.45,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      error!,
                      style: t.bodyMedium?.copyWith(
                        color: AppTheme.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  _PremiumSignInCta(
                    onPressed: busy ? null : onSubmit,
                    child: busy
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Continue to workspace',
                            style: t.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return panel;
  }
}

class _PremiumSignInCta extends StatelessWidget {
  const _PremiumSignInCta({required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: disabled ? 0.55 : 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: disabled
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1E40AF),
                    Color(0xFF2563EB),
                    Color(0xFF3B82F6),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
          color: disabled ? AppTheme.surfaceCard : null,
          boxShadow: disabled
              ? null
              : [
                  BoxShadow(
                    color: AppTheme.accent.withValues(alpha: 0.42),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(16),
            splashColor: Colors.white.withValues(alpha: 0.2),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginBrandHero extends StatelessWidget {
  const _LoginBrandHero({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final heroHeight = compact ? 300.0 : 680.0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accentDeep.withValues(alpha: 0.38),
            blurRadius: 48,
            offset: const Offset(0, 22),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: SizedBox(
          width: double.infinity,
          height: heroHeight,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1E3A8A),
                        Color(0xFF1D4ED8),
                        Color(0xFF2563EB),
                      ],
                      stops: [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.12),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.18),
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -40,
                top: -20,
                child: Icon(
                  Icons.blur_circular_rounded,
                  size: compact ? 120 : 200,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              Positioned(
                left: -30,
                bottom: 20,
                child: Icon(
                  Icons.trending_up_rounded,
                  size: compact ? 90 : 160,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 24 : 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.black.withValues(alpha: 0.22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'RETAIL POS',
                          style: t.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.4,
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 20 : 28),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: compact ? 72 : 88,
                            height: compact ? 72 : 88,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.22),
                                  Colors.white.withValues(alpha: 0.06),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              kAppLogoAsset,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.storefront_rounded,
                                color: Colors.white.withValues(alpha: 0.95),
                                size: compact ? 36 : 42,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              kAppName,
                              style: t.displaySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: compact ? 30 : 38,
                                height: 1.08,
                                letterSpacing: -0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: compact ? 16 : 22),
                      Text(
                        compact
                            ? 'Retail POS crafted for clarity and speed.'
                            : 'Point of sale, service desk, and cashflow — orchestrated in one refined workspace built for daily operations.',
                        style: t.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          height: 1.55,
                          fontWeight: FontWeight.w500,
                          fontSize: compact ? 15 : 16,
                        ),
                      ),
                      if (!compact) ...[
                        const SizedBox(height: 28),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: const [
                            _BrandTag(text: 'Sales'),
                            _BrandTag(text: 'Service'),
                            _BrandTag(text: 'Expenses'),
                            _BrandTag(text: 'History'),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandTag extends StatelessWidget {
  const _BrandTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.black.withValues(alpha: 0.2),
        border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Colors.white.withValues(alpha: 0.95),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
