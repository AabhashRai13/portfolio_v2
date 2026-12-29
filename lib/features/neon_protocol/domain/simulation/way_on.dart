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
  Iterable<Vector2> from(Vector2 here, {required int cells}) =>
      _field.pathFrom(here, cells: cells);
}
