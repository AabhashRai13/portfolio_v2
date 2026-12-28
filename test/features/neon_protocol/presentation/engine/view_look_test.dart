import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/view_look.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/test_levels.dart';

void main() {
  ViewLook under(AreaKind? area, {LevelTheme theme = LevelTheme.frontYard}) =>
      ViewLook.of(theme, area, isRoofed: true);

  test('a panelled room is warmer than one lit by strip lights', () {
    for (final panelled in [AreaKind.office, AreaKind.library, AreaKind.shed]) {
      for (final striplit in [AreaKind.hallway, AreaKind.classroom, null]) {
        expect(
          under(panelled).warmth,
          greaterThan(under(striplit).warmth),
          reason: '$panelled, $striplit',
        );
      }
    }
  });

  test('colours are fuller in the open than under strip lights', () {
    for (final theme in [LevelTheme.playground, LevelTheme.frontYard]) {
      expect(
        ViewLook.of(theme, AreaKind.yard, isRoofed: false).saturation,
        greaterThan(under(AreaKind.hallway, theme: theme).saturation),
      );
    }
  });

  test('the afternoon in the front yard is warmer than the playground', () {
    ViewLook inTheOpen(LevelTheme theme) =>
        ViewLook.of(theme, null, isRoofed: false);
    expect(
      inTheOpen(LevelTheme.frontYard).warmth,
      greaterThan(inTheOpen(LevelTheme.playground).warmth),
    );
  });

  test('the player is in the look of the place he stands in', () {
    final world = GameWorld(
      levelOf(
        theme: LevelTheme.frontYard,
        ['#' * 12, '#P...D,,,,,#', '#' * 12],
        areas: const [
          LevelArea(
            'Head',
            AreaKind.office,
            left: 8,
            top: 1,
            right: 10,
            bottom: 1,
          ),
        ],
      ),
    );
    ViewLook standingAt(double x) {
      world.player.position = Vector2(x, 1.5);
      return ViewLook.around(world);
    }

    expect(standingAt(2.5), ViewLook.afternoon);
    expect(standingAt(6.5), ViewLook.striplit);
    expect(standingAt(9.5), ViewLook.panelled);
  });
}
