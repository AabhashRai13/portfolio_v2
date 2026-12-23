import 'package:flutter/painting.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// The game's own pixel type, bundled in `assets/fonts/` and drawn by
/// `tool/generate_bunk_font.dart`.
abstract final class GameText {
  static const String family = 'BunkPixel';

  /// A letter stands in a line ten of its pixels tall.
  static const double _pixelsPerLine = 10;

  /// Each pixel of a letter is [scale] wide, so that none falls between two
  /// of the screen's. Text over the view casts a hard [shadow] to stay
  /// readable on anything.
  static TextStyle pixel(
    Color color, {
    int scale = 2,
    double height = 1,
    bool shadow = false,
  }) => TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w400,
    fontSize: _pixelsPerLine * scale,
    height: height,
    letterSpacing: 0,
    color: color,
    shadows: [
      if (shadow)
        Shadow(
          color: GamePalette.ink,
          offset: Offset(scale.toDouble(), scale.toDouble()),
        ),
    ],
  );
}
