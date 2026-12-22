import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

// Positions are 32-bit, so a body resting on a wall can round to inside it.
const double _contactSlop = 1e-4;

Vector2 moveCircle(
  LevelGrid grid,
  Vector2 position,
  Vector2 delta, {
  required double radius,
}) {
  assert(radius > 0 && radius < 0.5, 'A body must fit inside one cell');
  final steps = math.max(1, (delta.length / radius).ceil());
  final step = delta / steps.toDouble();
  final end = position.clone();
  for (var i = 0; i < steps; i++) {
    end.x = _slide(end.x, step.x, end.y, radius, grid.blocks);
    end.y = _slide(
      end.y,
      step.y,
      end.x,
      radius,
      (y, x) => grid.blocks(x, y),
    );
  }
  return end;
}

bool overlapsCell(Vector2 position, double radius, int x, int y) {
  final gapX = position.x - position.x.clamp(x, x + 1);
  final gapY = position.y - position.y.clamp(y, y + 1);
  final reach = radius - _contactSlop;
  return gapX * gapX + gapY * gapY < reach * reach;
}

double _slide(
  double from,
  double step,
  double across,
  double radius,
  bool Function(int along, int across) blocks,
) {
  if (step == 0) return from;
  final direction = step.sign.toInt();
  var to = from + step;
  final ahead = (to + direction * radius).floor();
  final nearEdge = direction > 0 ? ahead : ahead + 1;
  final last = (across + radius).floor();
  for (var lane = (across - radius).floor(); lane <= last; lane++) {
    if (!blocks(ahead, lane)) continue;
    final gap = across - across.clamp(lane, lane + 1);
    if (gap.abs() >= radius - _contactSlop) continue;
    final contact =
        nearEdge - direction * math.sqrt(radius * radius - gap * gap);
    to = direction > 0 ? math.min(to, contact) : math.max(to, contact);
  }
  return to;
}
