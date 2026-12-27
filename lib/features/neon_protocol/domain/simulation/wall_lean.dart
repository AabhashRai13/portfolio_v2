import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

/// Keeps a player's back to a wall: he slides along it, and where it ends he
/// puts his head out to look round the corner.
class WallLean {
  WallLean(this._grid);

  static const double _reach = Player.radius + 0.5;

  /// How squarely he has to walk away from the wall to leave it.
  static const double _stepsOff = 0.7;
  static const double _headReach = 0.45;
  static const double _keptBehindTheWall = 0.2;
  static const double _outPerSecond = 5;
  static const double _turnPerSecond = 3.5;

  /// How far a thumb on the stick strays without meaning another way. Two
  /// keys are never this near to each other.
  static final double _cosOfStraying = math.cos(math.pi / 6);

  final LevelGrid _grid;

  /// The push that he slides by and the view that it was given in, so that
  /// the view can turn round a corner without turning him about.
  Vector2? _push;
  double _viewAtPush = 0;
  Vector2? _roundTheCorner;
  bool _looksForHimself = false;

  bool isInReachOf(Player player) =>
      !player.isHiding &&
      !player.isTuckedUnder &&
      _wallBeside(player.position) != null;

  void toggle(Player player) {
    if (player.isLeaning) return letGo(player);
    if (!isInReachOf(player)) return;
    final outwards = _wallBeside(player.position)!;
    _push = null;
    player
      ..leaningFrom = outwards
      ..position = moveCircle(
        _grid,
        player.position,
        outwards * -_reach,
        radius: Player.radius,
      );
  }

  void letGo(Player player) {
    player
      ..leaningFrom = null
      ..headOut = 0;
    _roundTheCorner = null;
  }

  /// Whether what he leans on is so low that he has to keep down behind it.
  bool isBehindLowThing(Player player) {
    final outwards = player.leaningFrom;
    return outwards != null && _isLowAt(player.position, outwards);
  }

  /// Goes before the player's own move, and says which way that may take him.
  Vector2 guide(Player player, PlayerIntent intent, double dt) {
    final outwards = player.leaningFrom!;
    final push = Vector2(intent.forward, intent.strafe);
    if (_meansAnotherWay(push)) {
      _push = push;
      _viewAtPush = player.angle;
      _looksForHimself = false;
    }
    final way = _wayOf(player, intent);
    final isLostHold = !_isBackedAt(player.position, outwards);
    if (isLostHold || intent.run || way.dot(outwards) > _stepsOff) {
      letGo(player);
      return player.directionOf(intent);
    }
    final alongWall = Vector2(-outwards.y, outwards.x);
    final slide = alongWall * way.dot(alongWall);
    final edgeOfHim = player.position + slide.normalized() * _keptBehindTheWall;
    final isAtTheEnd = slide.length2 > 0 && !_isBackedAt(edgeOfHim, outwards);
    _roundTheCorner = isAtTheEnd ? slide.normalized() : null;
    _putHeadOut(player, dt);
    _lookRound(player, intent, outwards, dt);
    return isAtTheEnd ? Vector2.zero() : slide;
  }

  bool _meansAnotherWay(Vector2 push) {
    final before = _push;
    if (before == null) return true;
    final lengths = before.length * push.length;
    if (lengths == 0) return before != push;
    return before.dot(push) < lengths * _cosOfStraying;
  }

  Vector2 _wayOf(Player player, PlayerIntent intent) => Matrix2.rotation(
    _viewAtPush - player.angle,
  ).transform(player.directionOf(intent));

  void _putHeadOut(Player player, double dt) {
    final corner = _roundTheCorner;
    final change = _outPerSecond * dt * (corner == null ? -1 : 1);
    player.headOut = (player.headOut + change).clamp(0, 1);
    if (corner != null) player.headReach = corner * _headReach;
  }

  /// Turns the view past the corner for him, until he takes it over.
  void _lookRound(
    Player player,
    PlayerIntent intent,
    Vector2 outwards,
    double dt,
  ) {
    final corner = _roundTheCorner;
    if (corner == null) return;
    if (intent.turn != 0) _looksForHimself = true;
    if (_looksForHimself) return;
    final past = corner * 0.5 - outwards;
    final turn = player.bearingOf(past);
    final atMost = _turnPerSecond * dt;
    player.angle += turn.clamp(-atMost, atMost);
  }

  bool _isBackedAt(Vector2 position, Vector2 outwards) {
    final behind = position - outwards * _reach;
    return _grid.blocks(behind.x.floor(), behind.y.floor());
  }

  bool _isLowAt(Vector2 position, Vector2 outwards) {
    final behind = position - outwards * _reach;
    return _grid.tileAt(behind.x.floor(), behind.y.floor()).isLow;
  }

  /// The way out from the nearest wall that he stands square in front of.
  Vector2? _wallBeside(Vector2 at) {
    Vector2? outwards;
    var nearest = double.infinity;
    for (final way in [
      Vector2(1, 0),
      Vector2(-1, 0),
      Vector2(0, 1),
      Vector2(0, -1),
    ]) {
      if (!_isBackedAt(at, way)) continue;
      final gap = way.x != 0
          ? _toEdge(at.x, isAhead: way.x < 0)
          : _toEdge(at.y, isAhead: way.y < 0);
      if (gap >= nearest) continue;
      nearest = gap;
      outwards = way;
    }
    return outwards;
  }

  static double _toEdge(double along, {required bool isAhead}) {
    final within = along - along.floorToDouble();
    return math.max(0, isAhead ? 1 - within : within);
  }
}
