import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // Based on Stitch project's Tailwind design tokens (dark mode).
  static const Color backgroundDark = Color(0xFF131313); // background/surface
  static const Color surface = Color(0xFF131313);
  static const Color surfaceContainerLowest = Color(0xFF0E0E0E);
  static const Color surfaceContainerLow = Color(0xFF1C1B1B);
  static const Color surfaceContainer = Color(0xFF201F1F);
  static const Color surfaceContainerHigh = Color(0xFF2A2A2A);
  static const Color surfaceContainerHighest = Color(0xFF353534);
  static const Color surfaceVariant = Color(0xFF353534);

  static const Color outlineVariant = Color(0xFF5D3F3B);
  static const Color outline = Color(0xFFAD8883);

  static const Color primary = Color(0xFFFFB4AA);
  static const Color primaryContainer = Color(0xFFFF5545);
  static const Color inversePrimary = Color(0xFFC0000A);

  static const Color secondary = Color(0xFFFFBC7C);
  static const Color secondaryContainer = Color(0xFFFE9400);

  static const Color tertiary = Color(0xFFADC6FF);
  static const Color tertiaryContainer = Color(0xFF4B8EFF);
  static const Color tertiaryFixedDim = Color(0xFFADC6FF);

  static const Color onSurface = Color(0xFFE5E2E1);
  static const Color onSurfaceVariant = Color(0xFFE7BDB7);
  static const Color onPrimaryContainer = Color(0xFF5C0002);
  static const Color onPrimary = Color(0xFF690003);

  // Backwards-compatible aliases (used by non-auth screens).
  static const Color surfaceDark = surface;
  static const Color cardDark = surfaceContainerLow;
  static const Color divider = outlineVariant;

  static const Color emergencyRed = primaryContainer;
  static const Color emergencyRedDark = inversePrimary;
  static const Color emergencyRedGlow = Color(0x33FF5545);

  static const Color accentPurple = tertiaryContainer;
  static const Color accentBlue = tertiaryContainer;
  static const Color safeGreen = Color(0xFF00C853);
  static const Color warningAmber = secondaryContainer;

  static const Color textPrimary = onSurface;
  static const Color textSecondary = onSurfaceVariant;
  static const Color textHint = surfaceContainerHighest;

  // Convenience alias for error token.
  static const Color error = Color(0xFFFFB4AB);

  static ThemeData get darkTheme {
    final base = ThemeData.dark();

    return base.copyWith(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        primaryContainer: primaryContainer,
        secondary: secondary,
        tertiary: tertiary,
        surface: surface,
        error: Color(0xFFFFB4AB),
        onPrimary: onPrimary,
        onSecondary: Color(0xFF4B2800),
        onTertiary: Color(0xFF002E69),
        onSurface: onSurface,
        onError: Color(0xFF690005),
      ),
      textTheme: GoogleFonts.interTextTheme(base.textTheme).copyWith(
        headlineMedium: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w700, color: onSurface),
        titleLarge: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: onSurface),
        bodyLarge: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: onSurface),
        bodyMedium: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: onSurfaceVariant),
        labelLarge: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: onSurface, letterSpacing: 0.2),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
        iconTheme: const IconThemeData(color: onSurface),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryContainer,
          foregroundColor: onPrimaryContainer,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onSurface,
          side: const BorderSide(color: outlineVariant),
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: tertiary, width: 1.5),
        ),
        hintStyle: GoogleFonts.inter(fontSize: 14, color: surfaceContainerHighest),
        labelStyle: GoogleFonts.inter(fontSize: 14, color: onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      cardTheme: CardThemeData(
        color: surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

