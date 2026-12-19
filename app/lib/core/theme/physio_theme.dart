import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Locked Warm Clinical Atelier color palette per
/// .agents/rules/03-design-system-and-elder-ux.md.
class PhysioColors {
  PhysioColors._();

  static const Color paper = Color(0xFFFAF9F5);
  static const Color stone = Color(0xFFF2EFE7);
  static const Color white = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5E0D5);
  static const Color borderStrong = Color(0xFFD5CFC1);

  static const Color spruce = Color(0xFF11644D);
  static const Color spruceDark = Color(0xFF0C4D3B);
  static const Color sageWash = Color(0xFFE8F3EE);
  static const Color sageBorder = Color(0xFFC5E0D3);

  static const Color terracotta = Color(0xFFC84B24);
  static const Color clayWash = Color(0xFFFBECE7);
  static const Color clayBorder = Color(0xFFF0C6B8);

  static const Color ink = Color(0xFF181817);
  static const Color slate = Color(0xFF5E5B54);
  static const Color muted = Color(0xFF837F76);

  /// Exclusively for the 6-foot-readable Floor HUD Rep Counter block.
  static const Color hudObsidian = Color(0xFF141A17);
  static const Color hudMint = Color(0xFF74E3B4);
  static const Color hudAmber = Color(0xFFFFB27D);
}

class PhysioTheme {
  PhysioTheme._();

  static TextStyle telemetry({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w600,
    Color color = PhysioColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.ibmPlexMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData lightTheme() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: PhysioColors.ink,
      displayColor: PhysioColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: PhysioColors.paper,
      colorScheme: const ColorScheme.light(
        primary: PhysioColors.spruce,
        onPrimary: Colors.white,
        primaryContainer: PhysioColors.sageWash,
        onPrimaryContainer: PhysioColors.spruceDark,
        secondary: PhysioColors.terracotta,
        onSecondary: Colors.white,
        secondaryContainer: PhysioColors.clayWash,
        onSecondaryContainer: PhysioColors.terracotta,
        surface: PhysioColors.white,
        onSurface: PhysioColors.ink,
        surfaceContainerLowest: PhysioColors.white,
        surfaceContainerLow: PhysioColors.paper,
        surfaceContainer: PhysioColors.stone,
        outline: PhysioColors.border,
        outlineVariant: PhysioColors.border,
        error: PhysioColors.terracotta,
        onError: Colors.white,
      ),
      textTheme: baseTextTheme.copyWith(
        displaySmall: baseTextTheme.displaySmall?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          height: 1.18,
          color: PhysioColors.ink,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          height: 1.22,
          color: PhysioColors.ink,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          height: 1.28,
          color: PhysioColors.ink,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          height: 1.3,
          color: PhysioColors.ink,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          height: 1.35,
          color: PhysioColors.ink,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w400,
          height: 1.48,
          color: PhysioColors.ink,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.45,
          color: PhysioColors.slate,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
      cardTheme: CardThemeData(
        color: PhysioColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: PhysioColors.border, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: PhysioColors.spruce,
          foregroundColor: Colors.white,
          minimumSize: const Size(56, 60),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: PhysioColors.ink,
          backgroundColor: PhysioColors.white,
          minimumSize: const Size(56, 56),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: const BorderSide(color: PhysioColors.borderStrong, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PhysioColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PhysioColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PhysioColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: PhysioColors.spruce, width: 1.6),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PhysioColors.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: PhysioColors.paper,
        foregroundColor: PhysioColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: PhysioColors.ink,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}
