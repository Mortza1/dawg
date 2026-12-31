import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Core palette — CoD x Anime
  static const Color background = Color(0xFF06060A);
  static const Color surface = Color(0xFF0E0E16);
  static const Color surfaceVariant = Color(0xFF161624);
  static const Color surfaceElevated = Color(0xFF1C1C2E);

  // Accents
  static const Color accent = Color(0xFFFF6B00);       // fire orange
  static const Color accentGlow = Color(0xFFFF9240);
  static const Color accentBlue = Color(0xFF00C8FF);   // electric cyan
  static const Color accentRed = Color(0xFFFF1744);    // danger red
  static const Color neonGreen = Color(0xFF00FF87);    // kill-feed green

  // Text
  static const Color textPrimary = Color(0xFFF0F0FF);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9AA0B0);     // readable secondary text
  static const Color textDim = Color(0xFF3D3D5C);

  // Borders
  static const Color cardBorder = Color(0xFF1E1E2E);
  static const Color cardBorderActive = Color(0xFF2E2E4E);

  static const Color success = neonGreen;

  static ThemeData get darkTheme {
    final base = ThemeData.dark();
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accentBlue,
        surface: surface,
        background: background,
        error: accentRed,
      ),
      textTheme: GoogleFonts.rajdhaniTextTheme(base.textTheme).apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: GoogleFonts.rajdhani(
          color: textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 3,
        ),
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      useMaterial3: true,
    );
  }

  // Typography helpers
  static TextStyle headline(double size) => GoogleFonts.blackOpsOne(
    color: textPrimary,
    fontSize: size,
    letterSpacing: 1.5,
  );

  static TextStyle hud(double size) => GoogleFonts.orbitron(
    color: textPrimary,
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: 2,
  );

  static TextStyle label(double size) => GoogleFonts.rajdhani(
    color: textSecondary,
    fontSize: size,
    fontWeight: FontWeight.w600,
    letterSpacing: 2,
  );

  static TextStyle body(double size) => GoogleFonts.rajdhani(
    color: textPrimary,
    fontSize: size,
    fontWeight: FontWeight.w500,
    height: 1.5,
  );
}
