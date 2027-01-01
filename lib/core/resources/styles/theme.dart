import 'package:flutter/material.dart';

import 'package:my_portfolio/constants/colors.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';

final TextTheme _baseTextTheme = ThemeData.light().textTheme.apply(
  fontFamily: SiteText.bodyFamily,
);

ThemeData get kLightTheme => ThemeData.light().copyWith(
  scaffoldBackgroundColor: CustomColor.scaffoldBg,
  primaryColor: CustomColor.primary,
  colorScheme: const ColorScheme.light(
    primary: CustomColor.primary,
    secondary: CustomColor.secondary,
    tertiary: CustomColor.accent,
    surface: CustomColor.bgLight1,
  ),
  extensions: const <ThemeExtension<dynamic>>[
    HomePalette.light,
  ],
  textTheme: _baseTextTheme.copyWith(
    bodyLarge: _baseTextTheme.bodyLarge?.copyWith(
      color: CustomColor.textPrimary,
      fontSize: 16,
      letterSpacing: 0.5,
      height: 1.6,
    ),
    bodyMedium: _baseTextTheme.bodyMedium?.copyWith(
      color: CustomColor.textSecondary,
      fontSize: 14,
      letterSpacing: 0.25,
      height: 1.5,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: CustomColor.bgLight1,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: CustomColor.grey.withValues(alpha: 0.3),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: CustomColor.primary,
        width: 2,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: CustomColor.grey.withValues(alpha: 0.3),
      ),
    ),
    hoverColor: CustomColor.primary.withValues(alpha: 0.3),
    labelStyle: TextStyle(
      color: CustomColor.textSecondary.withValues(alpha: 0.8),
    ),
    floatingLabelStyle: const TextStyle(
      color: CustomColor.primary,
    ),
  ),
  iconTheme: const IconThemeData(
    color: CustomColor.primary,
    size: 24,
  ),
);
