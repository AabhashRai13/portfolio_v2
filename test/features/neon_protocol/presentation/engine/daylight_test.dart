import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/daylight.dart';

const _rows = ['WWWWWWWWW', 'GP..W...W', 'WWWWWWWWW'];
final LevelGrid _twoRooms = LevelGrid.parse(_rows, isIndoors: true);
final LevelGrid _twoYards = LevelGrid.parse(_rows);
final LevelGrid _porch = LevelGrid.parse(const [
  '#########',
  '#P..D,,,#',
  '#########',
]);
final LevelGrid _yardWithAPillar = LevelGrid.parse(const [
  '########',
  '#......#',
  '#......#',
  '#.#....#',
  '#......#',
  '#P.....#',
  '########',
]);

void main() {
  test('a room grows darker away from its window', () {
    final daylight = Daylight.of(_twoRooms, LevelTheme.corridors);
    expect(
      daylight.brightnessAt(1.5, 1.5),
      greaterThan(daylight.brightnessAt(2.5, 1.5)),
    );
  });

  test('daylight stops at a wall', () {
    final daylight = Daylight.of(_twoRooms, LevelTheme.corridors);
    expect(daylight.brightnessAt(6.5, 1.5), daylight.brightnessAt(7.5, 1.5));
  });

  test('it is equally bright everywhere outdoors', () {
    final daylight = Daylight.of(_twoYards, LevelTheme.playground);
    for (final x in [1.5, 3.2, 6.5]) {
      expect(daylight.brightnessAt(x, 1.5), closeTo(1, 1e-6));
    }
  });

  test('the open air lights a room through its door', () {
    final daylight = Daylight.of(_porch, LevelTheme.playground);
    expect(daylight.brightnessAt(2.5, 1.5), closeTo(1, 1e-6));
    expect(daylight.brightnessAt(5.5, 1.5), lessThan(1));
    expect(
      daylight.brightnessAt(5.5, 1.5),
      greaterThan(daylight.brightnessAt(7.5, 1.5)),
    );
  });

  group('a lamp', () {
    final lit = Daylight.of(
      _twoRooms,
      LevelTheme.corridors,
      lamps: const [CeilingLamp(6.5, 1.5)],
    );
    final unlit = Daylight.of(_twoRooms, LevelTheme.corridors);

    test('brightens what is under it and nothing far from it', () {
      expect(
        lit.brightnessAt(6.5, 1.5),
        greaterThan(unlit.brightnessAt(6.5, 1.5)),
      );
      expect(lit.brightnessAt(1.5, 1.5), unlit.brightnessAt(1.5, 1.5));
      expect(lit.lampGlowAt(6.5, 1.5), 1);
      expect(lit.lampGlowAt(1.5, 1.5), 0);
    });

    test('is left out of the light for what shows lamps itself', () {
      expect(
        lit.ambientAt(6.5, 1.5, alpha: 1),
        unlit.colorAt(6.5, 1.5, alpha: 1),
      );
      expect(
        lit.colorAt(6.5, 1.5, alpha: 1),
        isNot(lit.ambientAt(6.5, 1.5, alpha: 1)),
      );
    });
  });

  test('a wall in the open is brightest where it faces the sun', () {
    final daylight = Daylight.of(_twoYards, LevelTheme.playground);
    int redOn(double facingX, double facingY) =>
        daylight.sunlightOn(facingX: facingX, facingY: facingY, alpha: 1) >>
            16 &
        0xFF;
    expect(redOn(-1, 0), greaterThan(redOn(1, 0)));
    expect(redOn(0, 1), greaterThan(redOn(0, -1)));
  });

  group('what stands somewhere', () {
    test('takes the colour of the sun in the open', () {
      final daylight = Daylight.of(_yardWithAPillar, LevelTheme.frontYard);
      final light = daylight.lightOnWhatStandsAt(5.5, 1.5);
      expect(light.red, greaterThan(light.blue));
    });

    test('is lit cooler in the shadow that a wall throws', () {
      final daylight = Daylight.of(_yardWithAPillar, LevelTheme.frontYard);
      final inTheSun = daylight.lightOnWhatStandsAt(5.5, 1.5);
      final inShadow = daylight.lightOnWhatStandsAt(3.5, 2.5);
      expect(inShadow.red, lessThan(inTheSun.red));
      expect(inShadow.blue / inShadow.red, greaterThan(1));
    });

    test('leaves a shadow little by little', () {
      final daylight = Daylight.of(_yardWithAPillar, LevelTheme.frontYard);
      final reds = [
        for (var along = 0.0; along <= 2.4; along += 0.2)
          daylight
              .lightOnWhatStandsAt(
                3.01 + along * Daylight.sunTravelX,
                3 + along * Daylight.sunTravelY,
              )
              .red,
      ];
      for (var step = 1; step < reds.length; step++) {
        expect(reds[step], greaterThanOrEqualTo(reds[step - 1]));
        expect(reds[step] - reds[step - 1], lessThan(0.2));
      }
      expect(reds.last, greaterThan(reds.first));
    });

    test('is lit cool in a dim room, but brighter than the walls there', () {
      final daylight = Daylight.of(_porch, LevelTheme.playground);
      final light = daylight.lightOnWhatStandsAt(7.5, 1.5);
      final onWalls = daylight.colorAt(7.5, 1.5, alpha: 1);
      expect(light.blue, greaterThan(light.red));
      expect(light.red * 255, greaterThan(onWalls >> 16 & 0xFF));
      expect(light.blue * 255, greaterThan(onWalls & 0xFF));
    });

    test('is lit warmer under a lamp', () {
      final lit = Daylight.of(
        _twoRooms,
        LevelTheme.corridors,
        lamps: const [CeilingLamp(6.5, 1.5)],
      );
      final unlit = Daylight.of(_twoRooms, LevelTheme.corridors);
      final underLamp = lit.lightOnWhatStandsAt(6.5, 1.5);
      final inTheDark = unlit.lightOnWhatStandsAt(6.5, 1.5);
      expect(
        underLamp.red / underLamp.blue,
        greaterThan(inTheDark.red / inTheDark.blue),
      );
    });
  });
}
