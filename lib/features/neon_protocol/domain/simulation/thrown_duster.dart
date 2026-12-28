import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

/// A chalk duster in the air. It flies as a ball does, and goes off on the
/// first thing that it meets.
class ThrownDuster {
  ThrownDuster(this._flight);

  final ThrownBall _flight;

  Vector2 get position => _flight.position;

  /// Above the floor, in cells.
  double get height => _flight.height;

  /// Whether it has come down on anything.
  bool update(double dt, LevelGrid grid) =>
      _flight.update(dt, grid) || _flight.isAtRest;

  bool strikes(
    Vector2 centre, {
    required double within,
    required double tall,
  }) => _flight.strikes(centre, within: within, tall: tall);
}
