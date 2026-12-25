import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

// Positions are 32-bit, so a body resting on a wall can round to inside it.
const double _contactSlop = 1e-4;

/// Moves a body, which slides along walls and round their corners.
Vector2 moveCircle(
  LevelGrid grid,
  Vector2 position,
  Vector2 delta, {
  required double radius,
  bool isCrawling = false,
}) {
  assert(radius > 0 && radius < 0.5, 'A body must fit inside one cell');
  final steps = math.max(1, (delta.length / (radius / 2)).ceil());
  final step = delta / steps.toDouble();
  final end = position.clone();
  for (var i = 0; i < steps; i++) {
    end.add(step);
    _pushOutOfWalls(grid, end, radius, isCrawling: isCrawling);
  }
  return end;
}

bool overlapsCell(Vector2 position, double radius, int x, int y) =>
    _nearestPointOf(x, y, position).distanceTo(position) <
    radius - _contactSlop;

/// Leaves the nearest wall first. Beside a long wall that is the cell straight
/// ahead, so the seams between its cells never catch the body.
void _pushOutOfWalls(
  LevelGrid grid,
  Vector2 position,
  double radius, {
  required bool isCrawling,
}) {
  const mostWallsAtOnce = 3;
  for (var i = 0; i < mostWallsAtOnce; i++) {
    final contact = _nearestWallPoint(
      grid,
      position,
      radius,
      isCrawling: isCrawling,
    );
    if (contact == null) return;
    final away = position - contact;
    position.setFrom(contact + away.normalized() * radius);
  }
}

Vector2? _nearestWallPoint(
  LevelGrid grid,
  Vector2 position,
  double radius, {
  required bool isCrawling,
}) {
  Vector2? nearest;
  var distance = radius;
  final lastX = (position.x + radius).floor();
  final lastY = (position.y + radius).floor();
  for (var y = (position.y - radius).floor(); y <= lastY; y++) {
    for (var x = (position.x - radius).floor(); x <= lastX; x++) {
      if (!grid.blocks(x, y, isCrawling: isCrawling)) continue;
      final point = _nearestPointOf(x, y, position);
      final gap = point.distanceTo(position);
      if (gap >= distance) continue;
      nearest = point;
      distance = gap;
    }
  }
  return nearest;
}

Vector2 _nearestPointOf(int x, int y, Vector2 position) => Vector2(
  position.x.clamp(x, x + 1).toDouble(),
  position.y.clamp(y, y + 1).toDouble(),
);
