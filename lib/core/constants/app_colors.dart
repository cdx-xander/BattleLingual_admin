import 'package:flutter/material.dart';

/// Calm, low-distraction BattleLingual Admin & Staff Portal palette.
class AppColors {
  AppColors._();

  // Admin workspace surfaces & structural hairlines
  static const Color adminBg = Color(0xFF0E1019);
  static const Color adminSidebar = Color(0xFF131624);
  static const Color adminSurface = Color(0xFF181C2E);
  static const Color adminSurfaceAlt = Color(0xFF121523);
  static const Color adminSurfaceHover = Color(0xFF20263D);
  static const Color adminBorder = Color(0xFF282E47);
  static const Color adminBorderStrong = Color(0xFF3A4366);

  // Typography
  static const Color adminTextPrimary = Color(0xFFF4F6FB);
  static const Color adminTextSecondary = Color(0xFFA2ABC7);
  static const Color adminTextMuted = Color(0xFF727B96);

  // Auth backdrop gradient stops
  static const Color backgroundDark = Color(0xFF120D22);
  static const Color backgroundMid = Color(0xFF231942);

  // Brand & semantic accents
  static const Color accentGold = Color(0xFFF0BE4B);
  static const Color accentAmber = Color(0xFFDD7B28);
  static const Color highlightCyan = Color(0xFF56CCF2);
  static const Color highlightMagenta = Color(0xFFBD589B);
  static const Color success = Color(0xFF4C9A52);
  static const Color error = Color(0xFFD63846);

  // Legacy palette tokens retained for compatibility with unused painted components
  static const Color textPrimary = adminTextPrimary;
  static const Color buttonBlueLight = Color(0xFF253A6E);
  static const Color buttonBlueMid = Color(0xFF17244A);
  static const Color buttonBlueDark = Color(0xFF0D142B);
  static const Color buttonGoldDark = Color(0xFF8E5B1A);
  static const Color buttonGoldMid = Color(0xFFC98B2B);
  static const Color buttonGold = Color(0xFFF2BE46);
  static const Color buttonGoldLight = Color(0xFFFFE796);
  static const Color buttonShadow = Color(0xA606040D);
  static const Color borderGlow = Color(0xCCF2BE46);

  static const List<Color> paintedBorderColor = [
    buttonGoldDark,
    buttonGoldMid,
    buttonGold,
    buttonGoldLight,
    buttonGold,
    buttonGoldMid,
    buttonGoldDark,
  ];

  static const List<Color> paintedBackgroundColor = [
    buttonBlueLight,
    buttonBlueMid,
    buttonBlueDark,
  ];
}
