import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Apertronic Design System
/// Material Design 3 with "Smart Home" aesthetic
class AppTheme {
  // ═══════════════════════════════════════════════════
  // COLOR PALETTE
  // ═══════════════════════════════════════════════════
  static const Color smokeWhite = Color(0xFFF5F7FA);
  static const Color cobaltBlue = Color(0xFF2563EB);
  static const Color darkGray = Color(0xFF1E293B);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color softRed = Color(0xFFFEE2E2);
  static const Color subtleGray = Color(0xFF94A3B8);
  static const Color dividerColor = Color(0xFFE2E8F0);
  static const Color shimmer = Color(0xFFCBD5E1);

  // ═══════════════════════════════════════════════════
  // GRADIENTS
  // ═══════════════════════════════════════════════════
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cobaltBlue, Color(0xFF3B82F6), accentCyan],
  );

  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [darkGray, Color(0xFF0F172A)],
  );

  static const LinearGradient transmittingGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [successGreen, Color(0xFF34D399), accentCyan],
  );

  // ═══════════════════════════════════════════════════
  // SHADOWS
  // ═══════════════════════════════════════════════════
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: cobaltBlue.withValues(alpha: 0.08),
          blurRadius: 24,
          offset: const Offset(0, 8),
          spreadRadius: 0,
        ),
      ];

  static List<BoxShadow> get deepShadow => [
        BoxShadow(
          color: cobaltBlue.withValues(alpha: 0.25),
          blurRadius: 40,
          offset: const Offset(0, 16),
          spreadRadius: -4,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.1),
          blurRadius: 16,
          offset: const Offset(0, 4),
          spreadRadius: 0,
        ),
      ];

  static List<BoxShadow> get glowShadow => [
        BoxShadow(
          color: cobaltBlue.withValues(alpha: 0.4),
          blurRadius: 60,
          offset: const Offset(0, 0),
          spreadRadius: 4,
        ),
      ];

  static List<BoxShadow> get transmittingGlow => [
        BoxShadow(
          color: successGreen.withValues(alpha: 0.5),
          blurRadius: 60,
          offset: const Offset(0, 0),
          spreadRadius: 8,
        ),
      ];

  // ═══════════════════════════════════════════════════
  // THEME DATA
  // ═══════════════════════════════════════════════════
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: smokeWhite,
      colorScheme: ColorScheme.fromSeed(
        seedColor: cobaltBlue,
        brightness: Brightness.light,
        primary: cobaltBlue,
        onPrimary: Colors.white,
        secondary: accentCyan,
        surface: surfaceCard,
        onSurface: darkGray,
        error: dangerRed,
      ),
      textTheme: GoogleFonts.interTextTheme().copyWith(
        displayLarge: GoogleFonts.inter(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: darkGray,
          letterSpacing: -1.0,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: darkGray,
          letterSpacing: -0.5,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: darkGray,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: darkGray,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: darkGray,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: subtleGray,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: cobaltBlue,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: smokeWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: darkGray,
        ),
        iconTheme: const IconThemeData(color: darkGray),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cobaltBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: smokeWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: dividerColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cobaltBlue, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: GoogleFonts.inter(color: subtleGray, fontSize: 14),
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: darkGray,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfaceCard,
        selectedItemColor: cobaltBlue,
        unselectedItemColor: subtleGray,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}
