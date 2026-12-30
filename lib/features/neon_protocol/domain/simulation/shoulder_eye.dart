import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// Where a throw is meant to come down.
typedef ThrowTarget = ({Vector2 position, double height, bool isSomebody});

/// The place the player is watched from: behind him, above him and off his
/// right shoulder. Where walls leave it less room it comes in and climbs, but
/// only until he fills the view. From there on it stays where it is, and what
/// is between them is cut away.
class ShoulderEye {
  static const double furthestBack = 2.3;
  static const double nearestBack = 1.25;

  /// How far past the wall that it cuts through the cut goes.
  static const double _beyondTheCut = 0.03;
  static const double _toTheRight = 0.4;
  static const double _heightBehind = 0.74;
  static const double _heightUpClose = 0.93;

  /// How far the eye comes down with a player who gets down.
  static const double _downWithACrouch = 0.16;
  static const double _downWithACrawl = 0.42;
  static const double _downPerSecond = 1.6;
  static const double _headHeight = 0.68;
  static const double _headHeightCrouching = 0.42;
  static const double _headHeightTuckedUnder = 0.2;
  static const double _underPerSecond = 6;
  static const double _veilPerSecond = 7;

  /// Radians.
  static const double _lookDown = 0.17;
  static const double _roomFromWalls = 0.3;
  static const double _roomBeside = 0.35;

  /// A wall this near the line from the eye to the player fills that side
  /// of the picture. Just wider than half a doorway, so that the eye never
  /// looks through one from the room behind it.
  static const double _halfWidthOfView = 0.55;

  /// How far back into an opening that narrow the eye may still go: nearly
  /// the length of a doorway, whose far end then frames the view.
  static const double _intoAnOpening = 0.85;
  static const double _outPerSecond = 2.5;
  static const double _inPerSecond = 5;
  static const double _sidewaysPerSecond = 2.5;
  static const double _nextToNothing = 0.05;
  static const double _furthestWallThatMatters = furthestBack + 1;

  static const double _furthestThrow = 12;
  static const double _shortestThrow = 0.6;

  /// How far a throw carries when he looks level, and how much further, as a
  /// power of e, for each radian that he looks up.
  static const double _levelThrow = 6;
  static const double _furtherPerRadian = 2.4;
  static const double _chestHeight = 0.5;

  /// How far off a hunter the middle of the view may be and still count as
  /// on him: in cells to either side, or that share of the way to him, and
  /// in height for each cell of the way.
  static const double _aimAssistBeside = 0.4;
  static const double _aimAssistBesidePerCell = 0.06;
  static const double _aimAssistBelow = 0.15;
  static const double _aimAssistAbove = 0.08;
  static const double _highestIndoors = 0.9;
  static const double _highestOutdoors = 4;

  double x = 0;
  double y = 0;

  /// From 0 on the floor to 1 at the top of the walls.
  double height = _heightBehind;

  /// Radians above level that the middle of the view looks.
  double pitch = -_lookDown;

  /// Nothing nearer than this along the view is there to be seen.
  double cut = 0;

  /// How far the furniture between them has faded, from 0 to 1.
  double veil = 0;

  double _back = 0;
  double _aside = 0;
  double _down = 0;
  double _under = 0;
  final RayHit _hit = RayHit();

  /// How far behind the player the eye is, along the way he looks.
  double get back => _back;

  /// Goes straight to where it belongs, as at the start or after a jump.
  void settle(Player player, LevelGrid grid) =>
      follow(player, grid, double.infinity);

  void follow(Player player, LevelGrid grid, double dt) {
    final ahead = Vector2(math.cos(player.angle), math.sin(player.angle));
    final right = Vector2(-ahead.y, ahead.x);
    _down = _approach(_down, _downWith(player), _downPerSecond * dt);
    _stepBack(grid, player.position, -ahead, right, dt);
    final behindHim = player.position - ahead * _back;
    _stepAside(grid, behindHim + ahead * cut, right, dt);
    final place = behindHim + right * _aside;
    x = place.x;
    y = place.y;
    final closeness = 1 - _back / furthestBack;
    height =
        _heightBehind + (_heightUpClose - _heightBehind) * closeness - _down;
    pitch = player.pitch - _lookDown * (1 - _down / _heightBehind);
    _under = _approach(
      _under,
      player.isTuckedUnder ? 1 : 0,
      _underPerSecond * dt,
    );
    _joinHisEyes(player);
    final isBehindFurniture =
        grid.tileAt(x.floor(), y.floor()).isLow ||
        endOfLastLowTile(grid, place, player.position) != null;
    veil = _approach(veil, isBehindFurniture ? 1 : 0, _veilPerSecond * dt);
  }

  static double _downWith(Player player) {
    if (player.isCrawling) return _downWithACrawl;
    return player.isCrouching ? _downWithACrouch : 0;
  }

  /// Looks out of his own eyes where he has his head round a corner or lies
  /// under something, which leaves no room behind him.
  void _joinHisEyes(Player player) {
    final share = math.max(player.headOut, _under);
    if (share == 0) return;
    cut *= 1 - share;
    final head = player.position + player.headReach * player.headOut;
    final headHeight = _under > 0
        ? _headHeightTuckedUnder
        : player.isCrouching
        ? _headHeightCrouching
        : _headHeight;
    x += (head.x - x) * share;
    y += (head.y - y) * share;
    height += (headHeight - height) * share;
    pitch += (player.pitch - pitch) * share;
  }

  /// Comes in fast and goes back out slowly, and cuts away whatever wall it
  /// is then left beyond.
  void _stepBack(
    LevelGrid grid,
    Vector2 from,
    Vector2 backwards,
    Vector2 right,
    double dt,
  ) {
    final clear = _clearAlong(grid, from, backwards);
    final opening = _roomBeforeAnOpening(grid, from, backwards, right);
    final room = math
        .min(clear - _roomFromWalls, opening)
        .clamp(nearestBack, furthestBack);
    final pace = room < _back ? _inPerSecond : _outPerSecond;
    _back = _approach(_back, room, pace * dt).clamp(nearestBack, furthestBack);
    final beyondIt = _back - math.min(clear, opening);
    cut = beyondIt > 0 ? beyondIt + _beyondTheCut : 0;
  }

  /// How far back the eye can go before a wall to either side of its line
  /// to the player gets in the way.
  double _roomBeforeAnOpening(
    LevelGrid grid,
    Vector2 from,
    Vector2 backwards,
    Vector2 right,
  ) {
    var room = double.infinity;
    for (final side in const [-_halfWidthOfView, _halfWidthOfView]) {
      final beside = right * side;
      if (_clearAlong(grid, from, beside) < 1) continue;
      final clear = _clearAlong(grid, from + beside, backwards);
      room = math.min(room, clear + _intoAnOpening);
    }
    return room;
  }

  /// Keeps off the walls to both sides, which may be nearer for a moment
  /// while it moves over. Behind a wall, those at the cut are what counts.
  void _stepAside(LevelGrid grid, Vector2 from, Vector2 right, double dt) {
    final toRight = _clearAlong(grid, from, right);
    final toLeft = _clearAlong(grid, from, -right);
    final wanted = _between(
      _toTheRight * _back / furthestBack,
      least: _roomBeside - toLeft,
      most: toRight - _roomBeside,
    );
    _aside = _between(
      _approach(_aside, wanted, _sidewaysPerSecond * dt),
      least: _nextToNothing - toLeft,
      most: toRight - _nextToNothing,
    );
  }

  /// A hunter near the middle of the view, or else the floor as far off as he
  /// means to throw, or the wall in front of it.
  ThrowTarget targetOf(Player player, LevelGrid grid, List<Hunter> hunters) {
    final (aheadX, aheadY) = (math.cos(player.angle), math.sin(player.angle));
    final climb = math.tan(pitch);
    final isWalled = castRay(
      grid,
      x + aheadX * cut,
      y + aheadY * cut,
      aheadX,
      aheadY,
      _hit,
      maxDistance: _furthestThrow - cut,
    );
    final toWall = isWalled ? _hit.distance + cut : _furthestThrow;
    final hunter = _hunterInSight(player, grid, hunters, toWall, climb);
    if (hunter != null) {
      return (
        position: hunter.position.clone(),
        height: _chestHeight,
        isSomebody: true,
      );
    }
    final lob =
        _back + _levelThrow * math.exp(_furtherPerRadian * player.pitch);
    final hitsWall = isWalled && toWall <= lob;
    final reach = math.max(math.min(lob, toWall), _back + _shortestThrow);
    final (reachX, reachY) = (x + aheadX * reach, y + aheadY * reach);
    final isRoofed = grid.isRoofed(reachX.floor(), reachY.floor());
    return (
      position: Vector2(reachX, reachY),
      height: hitsWall
          ? (height + climb * reach).clamp(
              _nextToNothing,
              isRoofed ? _highestIndoors : _highestOutdoors,
            )
          : 0,
      isSomebody: false,
    );
  }

  /// The nearest one that the middle of the view is on or just beside.
  Hunter? _hunterInSight(
    Player player,
    LevelGrid grid,
    List<Hunter> hunters,
    double reach,
    double climb,
  ) {
    final (aheadX, aheadY) = (math.cos(player.angle), math.sin(player.angle));
    Hunter? nearest;
    var nearestAlong = reach + _aimAssistBeside;
    for (final hunter in hunters) {
      final (awayX, awayY) = (hunter.position.x - x, hunter.position.y - y);
      final along = awayX * aheadX + awayY * aheadY;
      final isInReach =
          along > _back + _shortestThrow / 2 && along < nearestAlong;
      if (!isInReach) continue;
      final beside = (awayY * aheadX - awayX * aheadY).abs();
      final isBesideHim =
          beside > math.max(_aimAssistBeside, along * _aimAssistBesidePerCell);
      final isUnderHim = climb < -height / along - _aimAssistBelow;
      final isOverHim =
          climb > (Hunter.height - height) / along + _aimAssistAbove;
      if (isBesideHim || isUnderHim || isOverHim) continue;
      if (!hasLineOfSight(grid, player.position, hunter.position)) continue;
      nearest = hunter;
      nearestAlong = along;
    }
    return nearest;
  }

  /// In lengths of [direction], and endless where no wall is near enough
  /// to matter.
  double _clearAlong(LevelGrid grid, Vector2 from, Vector2 direction) {
    final furthest = _furthestWallThatMatters / direction.length;
    final isBlocked = castRay(
      grid,
      from.x,
      from.y,
      direction.x,
      direction.y,
      _hit,
      maxDistance: furthest,
    );
    var clear = isBlocked ? _hit.distance : double.infinity;
    final isOverFurniture = _heightBehind - _down > TileType.lowHeight;
    if (isOverFurniture || !grid.hasLowTiles) return clear;
    eachLowTileOn(
      grid,
      from.x,
      from.y,
      direction.x,
      direction.y,
      (_, _, entry, _, {required crossedVertical}) =>
          clear = math.min(clear, entry),
      maxDistance: furthest,
    );
    return clear;
  }

  static double _approach(double from, double to, double atMost) =>
      from + (to - from).clamp(-atMost, atMost);

  /// In a gap too narrow for both limits, the middle of it.
  static double _between(
    double value, {
    required double least,
    required double most,
  }) => least > most ? (least + most) / 2 : value.clamp(least, most);
}
