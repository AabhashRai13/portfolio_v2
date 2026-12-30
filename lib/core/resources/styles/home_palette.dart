import 'package:flutter/material.dart';

/// Semantic colors for every page outside the blog.
///
/// A [ThemeExtension] with `.light` / `.dark` variants registered on `kLightTheme` / `kDarkTheme`, consumed via
/// `Theme.of(context).homePalette`.
@immutable
class HomePalette extends ThemeExtension<HomePalette> {
  const HomePalette({
    required this.sectionBackground,
    required this.surfaceCard,
    required this.surfaceMuted,
    required this.textStrong,
    required this.textSecondary,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.shadowColor,
    required this.linkActive,
    required this.mediaForeground,
  });

  /// Solid background for full-bleed sections (skills, contact outer).
  final Color sectionBackground;

  /// Elevated card/tile surface (skill cards, project cards, contact card).
  final Color surfaceCard;

  /// Muted surface for secondary tiles (footer, mobile skill tiles, chips).
  final Color surfaceMuted;

  /// Primary, high-emphasis text.
  final Color textStrong;

  /// Secondary, medium-emphasis text.
  final Color textSecondary;

  /// Brand primary accent.
  final Color primaryAccent;

  /// Brand secondary accent (coral).
  final Color secondaryAccent;

  /// Generic shadow color.
  final Color shadowColor;

  /// Link colour on hover/focus; meets 4.5:1 on the page background.
  final Color linkActive;

  /// Icons and text drawn over photos or video frames.
  final Color mediaForeground;

  static const HomePalette light = HomePalette(
    sectionBackground: Color(0xFFFFF1E6),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF7F8FA),
    textStrong: Color(0xFF5C4033),
    textSecondary: Color(0xFF6B4F3A),
    primaryAccent: Color(0xFFBFA181),
    secondaryAccent: Color(0xFFE6A4A4),
    shadowColor: Color(0xFF000000),
    linkActive: Color(0xFF9E4F52),
    mediaForeground: Color(0xFFFFFFFF),
  );

  static const HomePalette dark = HomePalette(
    sectionBackground: Color(0xFF1A1410),
    surfaceCard: Color(0xFF241C16),
    surfaceMuted: Color(0xFF2C231C),
    textStrong: Color(0xFFF2E4D1),
    textSecondary: Color(0xFFB8A896),
    primaryAccent: Color(0xFFD4B896),
    secondaryAccent: Color(0xFFE6A4A4),
    shadowColor: Color(0xFF000000),
    linkActive: Color(0xFFE6A4A4),
    mediaForeground: Color(0xFFFFFFFF),
  );

  @override
  HomePalette copyWith({
    Color? sectionBackground,
    Color? surfaceCard,
    Color? surfaceMuted,
    Color? textStrong,
    Color? textSecondary,
    Color? primaryAccent,
    Color? secondaryAccent,
    Color? shadowColor,
    Color? linkActive,
    Color? mediaForeground,
  }) {
    return HomePalette(
      sectionBackground: sectionBackground ?? this.sectionBackground,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textStrong: textStrong ?? this.textStrong,
      textSecondary: textSecondary ?? this.textSecondary,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      shadowColor: shadowColor ?? this.shadowColor,
      linkActive: linkActive ?? this.linkActive,
      mediaForeground: mediaForeground ?? this.mediaForeground,
    );
  }

  @override
  HomePalette lerp(ThemeExtension<HomePalette>? other, double t) {
    if (other is! HomePalette) return this;
    return HomePalette(
      sectionBackground: Color.lerp(
        sectionBackground,
        other.sectionBackground,
        t,
      )!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      textStrong: Color.lerp(textStrong, other.textStrong, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      linkActive: Color.lerp(linkActive, other.linkActive, t)!,
      mediaForeground: Color.lerp(mediaForeground, other.mediaForeground, t)!,
    );
  }
}

extension HomePaletteX on ThemeData {
  HomePalette get homePalette => extension<HomePalette>() ?? HomePalette.light;
}
