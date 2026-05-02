// lib/theme/mo_theme.dart
//
// MyOning v2 — Theme completo. Aplica a tu MaterialApp:
//
//   MaterialApp(theme: moTheme(), ...)
//
// Pega este archivo y pubspec.yaml: agrega google_fonts.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MoColors {
  static const cream      = Color(0xFFFBF9F5);
  static const creamSoft  = Color(0xFFF5F1E8);
  static const white      = Color(0xFFFFFFFF);

  static const caramel     = Color(0xFFC08A4F);
  static const caramelDark = Color(0xFF9A6E3F);
  static const caramelSoft = Color(0xFFF5E1C8);

  static const ink       = Color(0xFF2A2A2A);
  static const inkSoft   = Color(0xFF5A5A5A);
  static const inkMuted  = Color(0xFF888888);

  static const border     = Color(0xFFE8E0D3);
  static const borderSoft = Color(0xFFF0E9DC);

  static const successBg  = Color(0xFFD9FDD3);
  static const successInk = Color(0xFF1A5D2C);
  static const warnBg     = Color(0xFFFFF3CD);
  static const warnInk    = Color(0xFF6B4F00);
  static const dangerBg   = Color(0xFFFCE4E0);
  static const dangerInk  = Color(0xFFA33020);

  static const wa     = Color(0xFF25D366);
  static const waDark = Color(0xFF1FB855);
}

class MoR {
  static const double sm   = 6;
  static const double md   = 10;
  static const double lg   = 14;
  static const double xl   = 20;
  static const double pill = 999;
}

class MoSp {
  static const double x1  = 4;
  static const double x2  = 8;
  static const double x3  = 12;
  static const double x4  = 16;
  static const double x5  = 20;
  static const double x6  = 24;
  static const double x7  = 32;
  static const double x8  = 40;
}

class MoType {
  static TextStyle display(double size, {FontWeight weight = FontWeight.w600, Color? color}) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: weight,
        color: color ?? MoColors.ink,
        height: 1.2,
        letterSpacing: -0.3,
      );

  static TextStyle ui(double size, {FontWeight weight = FontWeight.w500, Color? color, double letterSpacing = 0}) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color ?? MoColors.ink,
        height: 1.45,
        letterSpacing: letterSpacing,
      );

  static TextStyle mono(double size, {FontWeight weight = FontWeight.w500, Color? color}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size,
        fontWeight: weight,
        color: color ?? MoColors.ink,
      );
}

ThemeData moTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: MoColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MoColors.caramel,
      primary: MoColors.caramel,
      surface: MoColors.cream,
      background: MoColors.cream,
      onPrimary: MoColors.white,
      brightness: Brightness.light,
    ),
    textTheme: GoogleFonts.interTextTheme(),
    appBarTheme: AppBarTheme(
      backgroundColor: MoColors.white,
      foregroundColor: MoColors.ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: MoColors.border)),
      titleTextStyle: MoType.display(17, weight: FontWeight.w600),
    ),
    cardTheme: CardTheme(
      color: MoColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.md),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MoColors.caramel,
        foregroundColor: MoColors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MoR.md)),
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MoColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: MoColors.border),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: MoColors.caramel, width: 1.5),
        borderRadius: BorderRadius.circular(MoR.sm),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: MoColors.white,
      selectedItemColor: MoColors.caramel,
      unselectedItemColor: MoColors.inkMuted,
      selectedLabelStyle: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600),
      unselectedLabelStyle: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w500),
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    dividerColor: MoColors.borderSoft,
  );
}

// ─── Helpers ──────────────────────────────────────────

String clp(int amount) {
  final s = amount.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '\$$buf';
}
// clp(18000) => '$18.000'
