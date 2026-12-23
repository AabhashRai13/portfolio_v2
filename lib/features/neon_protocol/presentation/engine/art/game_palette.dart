import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';

/// The colours of the screens and of what is drawn over the view. The school
/// and the people in it have their own beside their art.
abstract final class GamePalette {
  static const ink = Color(0xFF14191F);
  static const slate = Color(0xFF27313A);
  static const slateLight = Color(0xFF46545F);
  static const chalk = Color(0xFFF7F4EA);
  static const chalkDim = Color(0xFFC4C6BF);

  static const pencil = Color(0xFFFFC83D);
  static const alarm = Color(0xFFE5484D);
  static const exitGreen = Color(0xFF35B779);

  /// What far away things fade into under a roof.
  static const indoorHaze = Color(0xFF353A39);

  /// What far away things fade into in the open.
  static Color haze(LevelTheme theme) => switch (theme) {
    LevelTheme.playground => const Color(0xFFCFE0E6),
    LevelTheme.corridors => indoorHaze,
    LevelTheme.frontYard => const Color(0xFFF1DDBA),
  };
}
