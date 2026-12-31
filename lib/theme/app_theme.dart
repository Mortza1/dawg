import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // Ground and cards
  static const Color background = Color(0xFFF4F6FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color track = Color(0xFFE6E9F5); // empty bars, unticked boxes
  static const Color line = Color(0xFFE9ECF6);

  // Text
  static const Color textPrimary = Color(0xFF1D2142);
  static const Color textMuted = Color(0xFF5B6080);
  static const Color textDim = Color(0xFF9CA2BD); // disabled only

  // Accents. For text on white, go through [readable].
  static const Color accent = Color(0xFFFF7A2F);
  static const Color blue = Color(0xFF2E7BFF);
  static const Color green = Color(0xFF1DB574);
  static const Color violet = Color(0xFF7B61FF);
  static const Color gold = Color(0xFFF5B301);
  static const Color pink = Color(0xFFFF5C93);

  /// Also the Android launch background, so the splash starts without a flash.
  static const Color dawn = Color(0xFFFFD591);

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Figtree',
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(seedColor: accent).copyWith(
      primary: accent,
      onPrimary: textPrimary,
      surface: surface,
      onSurface: textPrimary,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: headline(22),
      iconTheme: const IconThemeData(color: textPrimary),
      systemOverlayStyle: overlay,
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      foregroundColor: readable(accent), textStyle: strong(15))),
  );

  static const SystemUiOverlayStyle overlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: surface,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  // ── Type ──────────────────────────────────────────────────────────────────

  static TextStyle headline(double size, [Color color = textPrimary]) => TextStyle(
    fontFamily: 'Bricolage', color: color, fontSize: size,
    fontWeight: FontWeight.w800, height: 1.12, letterSpacing: -size * 0.02,
  );

  static TextStyle strong(double size, [Color color = textPrimary]) => TextStyle(
    fontFamily: 'Figtree', color: color, fontSize: size,
    fontWeight: FontWeight.w700, height: 1.25,
  );

  static TextStyle body(double size, [Color color = textPrimary]) => TextStyle(
    fontFamily: 'Figtree', color: color, fontSize: size,
    fontWeight: FontWeight.w500, height: 1.4,
  );

  // ── Colour helpers ────────────────────────────────────────────────────────

  /// Beret colour for a rank: its own colour, taken down to something you'd wear.
  static Color kit(Color rank) => Color.lerp(rank, textPrimary, 0.22)!;

  static Color hex(String hex) => Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));

  /// A pale wash of [c], for card fills.
  static Color tint(Color c, [double amount = 0.12]) => Color.lerp(Colors.white, c, amount)!;

  /// [c] darkened until text in it passes 4.5:1 on its own pale tint.
  static Color readable(Color c) {
    final ground = tint(c).computeLuminance() + 0.05;
    var hsl = HSLColor.fromColor(c);
    while (ground / (hsl.toColor().computeLuminance() + 0.05) < 4.6 && hsl.lightness > 0) {
      hsl = hsl.withLightness(math.max(0, hsl.lightness - 0.02));
    }
    return hsl.toColor();
  }

  /// 'GYM DAY 1' in the data reads better as 'Gym day 1' on screen.
  static String sentence(String s) => s.isEmpty ? s : (s[0] + s.substring(1).toLowerCase())
      .replaceAllMapped(RegExp(r'\b(xp|uk)\b', caseSensitive: false), (m) => m[0]!.toUpperCase());
}
