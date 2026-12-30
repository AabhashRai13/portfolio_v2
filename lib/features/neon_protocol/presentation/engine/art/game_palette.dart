import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';

/// The colours of the screens and of what is drawn over the view: charcoal
/// panels, cream writing and a muted amber for whatever matters. The school
/// and the people in it have their own beside their art.
abstract final class GamePalette {
  static const ink = Color(0xFF1D1E22);
  static const slate = Color(0xFF303238);
  static const slateLight = Color(0xFF50535B);
  static const chalk = Color(0xFFF3E9CF);
  static const chalkDim = Color(0xFFB9B09A);

  static const pencil = Color(0xFFE2A94B);
  static const alarm = Color(0xFFD9564A);
  static const staff = Color(0xFF6FA8DC);
  static const exitGreen = Color(0xFF58B37E);

  /// What far away things fade into under a roof.
  static const indoorHaze = Color(0xFF2F3439);

  /// What far away things fade into in the open.
  static Color haze(LevelTheme theme) => switch (theme) {
    LevelTheme.playground => const Color(0xFFCFE0E6),
    LevelTheme.corridors => indoorHaze,
    LevelTheme.frontYard => const Color(0xFFF1DDBA),
  };
}
