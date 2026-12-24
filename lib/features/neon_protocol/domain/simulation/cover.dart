import 'package:my_portfolio/features/neon_protocol/domain/simulation/furniture.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:vector_math/vector_math.dart';

/// What a crouching player keeps out of sight with: the low things left
/// about the school, which he ducks behind, and the walls he presses to.
class Cover {
  Cover(this._grid, List<PlacedProp> props)
    : _props = [
        for (final prop in props)
          if (prop.kind.givesCover) Vector2(prop.x, prop.y),
      ];

  static const double _reachOfAProp = 0.8;

  /// Whoever stands this near looks over it.
  static const double _tooNearToHideFrom = 1.3;

  /// Cosine of how far to one side of the prop a watcher may stand.
  static const double _spread = 0.5;
  static const double _reachOfAWall = Player.radius + 0.15;
  static const double _visibilityAgainstAWall = 0.6;

  final LevelGrid _grid;
  final List<Vector2> _props;

  bool isUsedBy(Player player) =>
      player.isCrouching &&
      (propBeside(player) != null || wallBehind(player) != null);

  /// The nearest prop that a crouching player is down beside.
  Vector2? propBeside(Player player) {
    if (!player.isCrouching) return null;
    Vector2? nearest;
    var distance = _reachOfAProp;
    for (final prop in _props) {
      final gap = prop.distanceTo(player.position);
      if (gap > distance) continue;
      nearest = prop;
      distance = gap;
    }
    return nearest;
  }

  /// Whether a prop that the player is down beside stands between him and
  /// whoever looks from [from].
  bool hides(Player player, Vector2 from) {
    if (!player.isCrouching) return false;
    final toWatcher = from - player.position;
    if (toWatcher.length < _tooNearToHideFrom) return false;
    toWatcher.normalize();
    return _props.any((prop) {
      final toProp = prop - player.position;
      final gap = toProp.length;
      return gap > 0 &&
          gap <= _reachOfAProp &&
          toProp.dot(toWatcher) > gap * _spread;
    });
  }

  /// The way out from the nearest wall that a crouching player is pressed
  /// to, as a direction.
  Vector2? wallBehind(Player player) {
    if (!player.isCrouching) return null;
    final at = player.position;
    Vector2? away;
    var distance = _reachOfAWall;
    for (var y = at.y.floor() - 1; y <= at.y.floor() + 1; y++) {
      for (var x = at.x.floor() - 1; x <= at.x.floor() + 1; x++) {
        if (!_grid.blocks(x, y)) continue;
        final nearest = Vector2(
          at.x.clamp(x, x + 1).toDouble(),
          at.y.clamp(y, y + 1).toDouble(),
        );
        final gap = nearest.distanceTo(at);
        if (gap == 0 || gap >= distance) continue;
        away = (at - nearest)..normalize();
        distance = gap;
      }
    }
    return away;
  }

  /// How much slower than usual a player is made out.
  double visibilityShare(Player player) =>
      wallBehind(player) == null ? 1 : _visibilityAgainstAWall;
}
