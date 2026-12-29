import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

/// The shortest walk to whatever the player is after, which he is not shown
/// but which tells who stands in his way.
class WayOn {
  WayOn(LevelGrid grid) : _field = FlowField(grid, passesDoors: true);

  final FlowField _field;
  Cell? _goal;

  void leadTo(Cell goal) {
    if (goal == _goal) return;
    _goal = goal;
    _field.rebuild(goal.x, goal.y);
  }

  /// The middles of the next [cells] cells of it, from [here] on.
  Iterable<Vector2> from(Vector2 here, {required int cells}) sync* {
    var (x, y) = (here.x.floor(), here.y.floor());
    for (var step = 0; step < cells; step++) {
      final next = _nextAfter(x, y);
      if (next == null) return;
      (x, y) = next;
      yield Vector2(x + 0.5, y + 0.5);
    }
  }

  (int, int)? _nextAfter(int x, int y) {
    final distance = _field.distanceAt(x, y);
    if (distance <= 0) return null;
    for (final (dx, dy) in const [(1, 0), (0, 1), (-1, 0), (0, -1)]) {
      if (_field.distanceAt(x + dx, y + dy) == distance - 1) {
        return (x + dx, y + dy);
      }
    }
    return null;
  }
}
