import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

/// Mutable so that one instance serves every ray of a frame.
class RayHit {
  double distance = 0;
  double textureU = 0;
  TileType tile = TileType.floor;
  int cellX = 0;
  int cellY = 0;
  bool crossedVertical = false;
}

/// [RayHit.distance] counts lengths of the direction vector rather than world
/// units, so casting along `forward + right * k` gives fish-eye free depths.
/// With [movingDoorsAreShut], only a fully open door lets the ray through.
bool castRay(
  LevelGrid grid,
  double x,
  double y,
  double dirX,
  double dirY,
  RayHit out, {
  double maxDistance = 24,
  bool movingDoorsAreShut = false,
}) {
  var cellX = x.floor();
  var cellY = y.floor();
  final stepX = dirX < 0 ? -1 : 1;
  final stepY = dirY < 0 ? -1 : 1;
  final deltaX = dirX == 0 ? double.infinity : 1 / dirX.abs();
  final deltaY = dirY == 0 ? double.infinity : 1 / dirY.abs();
  var nextX = dirX == 0
      ? double.infinity
      : (dirX < 0 ? x - cellX : cellX + 1 - x) * deltaX;
  var nextY = dirY == 0
      ? double.infinity
      : (dirY < 0 ? y - cellY : cellY + 1 - y) * deltaY;

  while (true) {
    final crossedVertical = nextX < nextY;
    var distance = crossedVertical ? nextX : nextY;
    if (distance > maxDistance || distance == double.infinity) return false;
    if (crossedVertical) {
      cellX += stepX;
      nextX += deltaX;
    } else {
      cellY += stepY;
      nextY += deltaY;
    }

    final tile = grid.tileAt(cellX, cellY);
    final isDoor = tile == TileType.door;
    if (!isDoor && !tile.isWall) continue;
    if (isDoor) distance += (crossedVertical ? deltaX : deltaY) / 2;

    final along = crossedVertical ? y + dirY * distance : x + dirX * distance;
    var textureU = along - along.floorToDouble();
    if (isDoor) {
      final openness = grid.doorAt(cellX, cellY)!.openness;
      final gap = movingDoorsAreShut && openness < 1 ? 0.0 : openness;
      final leftCell = along.floor() != (crossedVertical ? cellY : cellX);
      if (leftCell || textureU < gap) continue;
      textureU -= gap;
    }
    if (distance > maxDistance) return false;

    out
      ..distance = distance
      ..textureU = textureU
      ..tile = tile
      ..cellX = cellX
      ..cellY = cellY
      ..crossedVertical = crossedVertical;
    return true;
  }
}

final _sightHit = RayHit();

bool hasLineOfSight(LevelGrid grid, Vector2 from, Vector2 to) => !castRay(
  grid,
  from.x,
  from.y,
  to.x - from.x,
  to.y - from.y,
  _sightHit,
  maxDistance: 1,
);

/// As [hasLineOfSight], for somebody who may lie in a hatch: the cell that
/// [to] is in never hides it.
bool hasLineOfSightInto(LevelGrid grid, Vector2 from, Vector2 to) =>
    hasLineOfSight(grid, from, to) ||
    _sightHit.cellX == to.x.floor() && _sightHit.cellY == to.y.floor();

/// Told of a low tile that a ray passes over, with the distances at which the
/// ray enters and leaves it.
typedef OnLowTile =
    void Function(
      int cellX,
      int cellY,
      double entry,
      double exit, {
      required bool crossedVertical,
    });

/// Finds the low tiles on a ray, nearest first. The one that it starts in
/// counts only [withStart]. Distances are measured as by [castRay].
void eachLowTileOn(
  LevelGrid grid,
  double x,
  double y,
  double dirX,
  double dirY,
  OnLowTile onLowTile, {
  required double maxDistance,
  bool withStart = false,
}) {
  var cellX = x.floor();
  var cellY = y.floor();
  final stepX = dirX < 0 ? -1 : 1;
  final stepY = dirY < 0 ? -1 : 1;
  final deltaX = dirX == 0 ? double.infinity : 1 / dirX.abs();
  final deltaY = dirY == 0 ? double.infinity : 1 / dirY.abs();
  var nextX = dirX == 0
      ? double.infinity
      : (dirX < 0 ? x - cellX : cellX + 1 - x) * deltaX;
  var nextY = dirY == 0
      ? double.infinity
      : (dirY < 0 ? y - cellY : cellY + 1 - y) * deltaY;
  if (withStart && grid.tileAt(cellX, cellY).isLow) {
    onLowTile(
      cellX,
      cellY,
      0,
      math.min(maxDistance, math.min(nextX, nextY)),
      crossedVertical: false,
    );
  }
  while (true) {
    final crossedVertical = nextX < nextY;
    final entry = crossedVertical ? nextX : nextY;
    if (entry >= maxDistance) return;
    if (crossedVertical) {
      cellX += stepX;
      nextX += deltaX;
    } else {
      cellY += stepY;
      nextY += deltaY;
    }
    if (!grid.tileAt(cellX, cellY).isLow) continue;
    onLowTile(
      cellX,
      cellY,
      entry,
      math.min(maxDistance, math.min(nextX, nextY)),
      crossedVertical: crossedVertical,
    );
  }
}

/// How far along the way between two points the last low tile on it ends, from
/// 0 to 1, if there is one.
double? endOfLastLowTile(LevelGrid grid, Vector2 from, Vector2 to) {
  double? end;
  eachLowTileOn(
    grid,
    from.x,
    from.y,
    to.x - from.x,
    to.y - from.y,
    (_, _, _, exit, {required crossedVertical}) => end = exit,
    maxDistance: 1,
  );
  return end;
}
