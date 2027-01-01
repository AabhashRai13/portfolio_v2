import 'package:flutter/material.dart';

import 'package:my_portfolio/constants/dark_colors.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';

final TextTheme _baseTextTheme = ThemeData.dark().textTheme.apply(
  fontFamily: SiteText.bodyFamily,
);

ThemeData get kDarkTheme => ThemeData.dark().copyWith(
  scaffoldBackgroundColor: DarkColor.scaffoldBg,
  primaryColor: DarkColor.primary,
  colorScheme: const ColorScheme.dark(
    primary: DarkColor.primary,
    secondary: DarkColor.secondary,
    tertiary: DarkColor.accent,
    surface: DarkColor.surfaceElevated,
    onSurface: DarkColor.textPrimary,
  ),
  extensions: const <ThemeExtension<dynamic>>[
    HomePalette.dark,
  ],
  textTheme: _baseTextTheme.copyWith(
    bodyLarge: _baseTextTheme.bodyLarge?.copyWith(
      color: DarkColor.textPrimary,
      fontSize: 16,
      letterSpacing: 0.5,
      height: 1.6,
    ),
    bodyMedium: _baseTextTheme.bodyMedium?.copyWith(
      color: DarkColor.textSecondary,
      fontSize: 14,
      letterSpacing: 0.25,
      height: 1.5,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: DarkColor.surfaceSubtle,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: DarkColor.borderSoft),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: DarkColor.primary,
        width: 2,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: DarkColor.borderSoft),
    ),
    hoverColor: DarkColor.primary.withValues(alpha: 0.12),
    labelStyle: const TextStyle(color: DarkColor.textSecondary),
    floatingLabelStyle: const TextStyle(color: DarkColor.primary),
    hintStyle: const TextStyle(color: DarkColor.textMuted),
  ),
  iconTheme: const IconThemeData(
    color: DarkColor.primary,
    size: 24,
  ),
);
