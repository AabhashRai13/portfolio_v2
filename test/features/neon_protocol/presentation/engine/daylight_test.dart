import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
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
}
