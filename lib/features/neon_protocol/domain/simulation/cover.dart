import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/furniture.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// What keeps a player out of sight: the furniture and the low things left
/// about the school, which he gets down behind, and the walls he leans on.
class Cover {
  Cover(this._grid, List<PlacedProp> props)
    : _props = [
        for (final prop in props)
          if (prop.kind.givesCover) Vector2(prop.x, prop.y),
      ];

  static const double _reachOfAProp = 0.8;
  static const double _reachOfFurniture = Player.radius + 0.3;

  /// Whoever stands this near looks over it.
  static const double _tooNearToHideFrom = 1.3;

  /// Cosine of how far to one side of the prop a watcher may stand.
  static const double _spread = 0.5;
  static const double _visibilityAgainstAWall = 0.6;

  static const double _eyesOfAHunter = 0.75;
  static const double _topOfACrouch = 0.42;
  static const double _topOfACrawl = 0.2;

  final LevelGrid _grid;
  final List<Vector2> _props;

  bool isUsedBy(Player player) =>
      player.isTuckedUnder ||
      player.isLeaning ||
      propBeside(player) != null ||
      _isBesideFurniture(player);

  /// The nearest prop that a player who keeps low is down beside.
  Vector2? propBeside(Player player) {
    if (!player.isLow) return null;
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

  bool _isBesideFurniture(Player player) {
    if (!player.isLow) return false;
    final Vector2(:x, :y) = player.position;
    return const [(1, 0), (-1, 0), (0, 1), (0, -1)].any((way) {
      final besideX = (x + way.$1 * _reachOfFurniture).floor();
      final besideY = (y + way.$2 * _reachOfFurniture).floor();
      return _grid.tileAt(besideX, besideY).isLow;
    });
  }

  /// Whether something low stands between a player who is down and whoever
  /// looks from [from]. [at] is the part of him that is looked at.
  bool hides(Player player, Vector2 from, {Vector2? at}) {
    if (!player.isLow) return false;
    return _isBehindFurniture(player, from, at ?? player.position) ||
        _isBehindAProp(player, from);
  }

  /// The furniture hides whatever is below the line from a hunter's eyes over
  /// its far edge, so it is worth staying close to and worth lying flat behind.
  bool _isBehindFurniture(Player player, Vector2 from, Vector2 at) {
    final edge = endOfLastLowTile(_grid, from, at);
    if (edge == null) return false;
    final top = player.isCrawling ? _topOfACrawl : _topOfACrouch;
    final sightOverEdge = _eyesOfAHunter + (top - _eyesOfAHunter) * edge;
    return sightOverEdge < TileType.lowHeight;
  }

  bool _isBehindAProp(Player player, Vector2 from) {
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

  /// How much slower than usual a player is made out.
  double visibilityShare(Player player) =>
      player.isLeaning ? _visibilityAgainstAWall : 1;
}
