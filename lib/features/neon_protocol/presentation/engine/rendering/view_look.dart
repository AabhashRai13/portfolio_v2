import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';

/// How the colours of a place are shifted once it is drawn.
class ViewLook {
  const ViewLook({
    required this.contrast,
    required this.saturation,
    required this.warmth,
  });

  /// The look of where somebody stands: of the weather in the open, and of
  /// the kind of room under a roof.
  factory ViewLook.of(
    LevelTheme theme,
    AreaKind? area, {
    required bool isRoofed,
  }) {
    if (!isRoofed) return theme == LevelTheme.frontYard ? afternoon : openAir;
    return switch (area) {
      AreaKind.office || AreaKind.library || AreaKind.shed => panelled,
      _ => striplit,
    };
  }

  /// The look of where the player stands.
  factory ViewLook.around(GameWorld world) {
    final at = world.player.position;
    final (x, y) = (at.x.floor(), at.y.floor());
    return ViewLook.of(
      world.level.theme,
      world.level.areaAt(x, y)?.kind,
      isRoofed: world.grid.isRoofed(x, y),
    );
  }

  static const plain = ViewLook(contrast: 1, saturation: 1, warmth: 0);
  static const openAir = ViewLook(contrast: 1.05, saturation: 1.1, warmth: 0);
  static const afternoon = ViewLook(
    contrast: 1.06,
    saturation: 1.12,
    warmth: 0.025,
  );
  static const striplit = ViewLook(
    contrast: 1.05,
    saturation: 0.94,
    warmth: -0.025,
  );
  static const panelled = ViewLook(
    contrast: 1.1,
    saturation: 1.06,
    warmth: 0.035,
  );

  /// How far light and dark are pushed apart, where 1 leaves them be.
  final double contrast;

  /// How full the colours are, where 1 leaves them be and 0 is grey.
  final double saturation;

  /// The share that red gains and blue loses.
  final double warmth;
}
