import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Color system:
/// - Base: background `#F8FAFC`, cards `#FFFFFF`, border `#E2E8F0`
/// - Brand: blue `#2563EB`, dark blue `#1E40AF`
/// - Functional: profit `#16A34A`, expense `#DC2626`, neutral `#64748B`
///
/// Motion: use these for custom animations so timing stays consistent app-wide.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 220);
  static const Duration medium = Duration(milliseconds: 400);
  static const Duration slow = Duration(milliseconds: 560);
  static const Duration sheet = Duration(milliseconds: 380);

  /// Default “liquid” easing — soft acceleration and deceleration.
  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
}

/// Smooth overscroll on all platforms (touch + mouse drag).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
  };
}

class AppTheme {
  // —— Base ——
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  static const Color background = Color(0xFFF8FAFC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);

  /// Soft fills for KPI / chips (pairs with functional colors).
  static const Color brandTint = Color(0xFFEFF6FF);
  static const Color profitTint = Color(0xFFF0FDF4);
  static const Color expenseTint = Color(0xFFFEF2F2);

  static const Color bgCanvas = background;
  static const Color bgCanvasEnd = background;
  static const Color bgDeep = black;

  static const Color surfaceLight = card;
  static const Color surfaceMuted = card;
  static const Color surfaceInner = Color(0xFF141414);
  static const Color surfaceCard = Color(0xFFE2E8F0);
  static const Color stroke = Color(0x24000000);
  static const Color strokeLight = border;

  /// Soft gray hairline for cards, panels, and chrome (light mode).
  static const Color cardBorderLite = Color(0xFFCBD5E1);

  // —— Glass morphism (light UI) ——
  /// Backdrop blur strength for frosted panels.
  static const double glassBlurSigma = 18;

  /// Frosted fill (~58% white) — use over the gradient canvas.
  static const Color glassFill = Color(0x94FFFFFF);

  /// Hairline highlight on glass edges.
  static const Color glassBorder = Color(0x73FFFFFF);

  /// Slightly stronger edge when stacking glass on glass.
  static const Color glassBorderMuted = Color(0x55CBD5E1);

  // —— Primary (brand) ——
  static const Color accent = Color(0xFF2563EB);
  static const Color accentDeep = Color(0xFF1E40AF);
  static const Color accentCyan = accent;
  static const Color accentIndigo = accentDeep;
  static const Color accentSoft = Color(0x1F2563EB);
  static const Color onAccent = white;

  // —— Text ——
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF64748B);

  static const Color navUnselected = textSecondaryLight;
  static const Color shellDark = white;
  static const Color shellOnDark = textPrimaryLight;
  static const Color shellMuted = textSecondaryLight;
  static const Color shellSelected = accent;

  // —— Functional ——
  static const Color profit = Color(0xFF16A34A);
  static const Color expense = Color(0xFFDC2626);

  static const Color success = profit;
  static const Color moneyGreen = profit;
  static const Color danger = expense;
  static const Color warning = Color(0xFFD97706);
  static const Color info = accent;

  static Color kpiIconFill(Color role) {
    if (role == profit) return profitTint;
    if (role == expense) return expenseTint;
    return brandTint;
  }

  static Color kpiIconBorder(Color role) {
    if (role == profit) return const Color(0xFFBBF7D0);
    if (role == expense) return const Color(0xFFFECACA);
    return const Color(0xFFBFDBFE);
  }

  /// Hero, login panel, branded headers (replaces flat black).
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E3A8A), Color(0xFF1D4ED8), Color(0xFF2563EB)],
    stops: [0.0, 0.42, 1.0],
  );

  static const LinearGradient brandGradientSoft = LinearGradient(
    colors: [Color(0x142563EB), Color(0x0A1E40AF)],
  );

  static const LinearGradient surfaceSheenDark = LinearGradient(
    colors: [Color(0xFF1A1A1A), black],
  );

  static const LinearGradient surfaceSheenLight = LinearGradient(
    colors: [card, background],
  );

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: accent,
        onPrimary: white,
        primaryContainer: accentSoft,
        onPrimaryContainer: accentDeep,
        secondary: textSecondaryLight,
        onSecondary: white,
        surface: surfaceLight,
        onSurface: textPrimaryLight,
        onSurfaceVariant: textSecondaryLight,
        error: danger,
        outline: strokeLight,
      ),
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(bodyColor: textPrimaryLight, displayColor: textPrimaryLight);

    return base.copyWith(
      scaffoldBackgroundColor: bgCanvas,
      textTheme: textTheme.copyWith(
        displaySmall: GoogleFonts.plusJakartaSans(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          color: textPrimaryLight,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          letterSpacing: -0.9,
          fontWeight: FontWeight.w800,
          color: textPrimaryLight,
        ),
        headlineSmall: textTheme.headlineSmall?.copyWith(
          letterSpacing: -0.6,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          letterSpacing: -0.35,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        labelLarge: textTheme.labelLarge?.copyWith(
          letterSpacing: 0.2,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: textTheme.bodyLarge?.copyWith(
          height: 1.45,
          color: textPrimaryLight,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          height: 1.4,
          color: textSecondaryLight,
        ),
        bodySmall: textTheme.bodySmall?.copyWith(color: textSecondaryLight),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: textPrimaryLight,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xE8FFFFFF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorderLite, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorderLite, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent, width: 2),
        ),
        labelStyle: const TextStyle(color: textSecondaryLight),
        floatingLabelStyle: const TextStyle(color: accentDeep),
        hintStyle: TextStyle(color: textSecondaryLight.withValues(alpha: 0.9)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return accent.withValues(alpha: 0.35);
            }
            return accent;
          }),
          foregroundColor: const WidgetStatePropertyAll(white),
          textStyle: WidgetStatePropertyAll(
            textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: const BorderSide(color: strokeLight),
          foregroundColor: textPrimaryLight,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentDeep,
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: strokeLight, thickness: 1),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        selectedIconTheme: const IconThemeData(color: accent, size: 26),
        unselectedIconTheme: const IconThemeData(
          color: navUnselected,
          size: 24,
        ),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: accent,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
        unselectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: navUnselected,
          fontWeight: FontWeight.w600,
        ),
        indicatorColor: accentSoft,
        labelType: NavigationRailLabelType.all,
        minWidth: 92,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xDDF8FAFC),
        selectedColor: accentSoft,
        labelStyle: textTheme.labelLarge,
        side: const BorderSide(color: cardBorderLite, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: cardBorderLite, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        indicatorColor: accentSoft,
        height: 72,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          final base = textTheme.labelLarge;
          return base?.copyWith(
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            letterSpacing: 0.15,
            color: selected ? accent : navUnselected,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accent : navUnselected,
            size: 24,
          );
        }),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: textSecondaryLight,
        ),
        labelColor: accentDeep,
        unselectedLabelColor: textSecondaryLight,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: accentSoft,
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimaryLight,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: strokeLight,
        circularTrackColor: strokeLight,
      ),
      // Fluid ink + touch targets (Material 3 sparkle ripple).
      splashFactory: InkSparkle.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xEAFFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 420),
        verticalOffset: 14,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xE8FFFFFF),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: accent,
        onPrimary: white,
        secondary: textSecondaryLight,
        surface: surfaceInner,
        onSurface: white,
        error: expense,
      ),
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(bodyColor: const Color(0xFFE5E5E5), displayColor: white);

    return base.copyWith(scaffoldBackgroundColor: black, textTheme: textTheme);
  }

  static BoxDecoration gradientBackground() {
    return const BoxDecoration(color: bgCanvas);
  }
}
