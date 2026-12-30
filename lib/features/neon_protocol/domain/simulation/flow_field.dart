import 'dart:typed_data';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

/// Walking distances from every open cell to one target cell.
class FlowField {
  FlowField(this._grid, {this.passesDoors = false})
    : _distances = Int32List(_grid.width * _grid.height)
        ..fillRange(0, _grid.width * _grid.height, _unreachable),
      _queue = Int32List(_grid.width * _grid.height);

  static const int _unreachable = -1;
  static const List<(int, int)> _neighbours = [
    (1, 0),
    (0, 1),
    (-1, 0),
    (0, -1),
  ];

  final LevelGrid _grid;

  /// Whether shut doors count as open, for those who will open them.
  final bool passesDoors;
  final Int32List _distances;
  final Int32List _queue;

  /// Whether it leads to something that can only be stood beside.
  bool get endsAtAnObstacle => _endsAtAnObstacle;
  bool _endsAtAnObstacle = false;

  /// The middle of the cell that it leads to.
  final Vector2 goal = Vector2.zero();

  void rebuild(int targetX, int targetY) {
    _endsAtAnObstacle = _isShut(targetX, targetY);
    goal.setValues(targetX + 0.5, targetY + 0.5);
    _distances.fillRange(0, _distances.length, _unreachable);
    final target = targetY * _grid.width + targetX;
    _distances[target] = 0;
    _queue[0] = target;
    var queued = 1;
    for (var next = 0; next < queued; next++) {
      final cell = _queue[next];
      final x = cell % _grid.width;
      final y = cell ~/ _grid.width;
      for (final (stepX, stepY) in _neighbours) {
        if (_isShut(x + stepX, y + stepY)) continue;
        final neighbour = cell + stepY * _grid.width + stepX;
        if (_distances[neighbour] != _unreachable) continue;
        _distances[neighbour] = _distances[cell] + 1;
        _queue[queued++] = neighbour;
      }
    }
  }

  bool _isShut(int x, int y) {
    final isPassableDoor = passesDoors && _grid.doorAt(x, y) != null;
    return !isPassableDoor && _grid.blocks(x, y);
  }

  bool leadsTo(int x, int y) => distanceAt(x, y) == 0;

  int distanceAt(int x, int y) {
    final isInside = x >= 0 && x < _grid.width && y >= 0 && y < _grid.height;
    return isInside ? _distances[y * _grid.width + x] : _unreachable;
  }

  /// The middles of the next [cells] cells on the way there, from [here] on.
  Iterable<Vector2> pathFrom(Vector2 here, {required int cells}) sync* {
    var (x, y) = (here.x.floor(), here.y.floor());
    for (var step = 0; step < cells; step++) {
      final next = _nextAfter(x, y);
      if (next == null) return;
      (x, y) = next;
      yield Vector2(x + 0.5, y + 0.5);
    }
  }

  (int, int)? _nextAfter(int x, int y) {
    final distance = distanceAt(x, y);
    if (distance <= 0) return null;
    for (final (stepX, stepY) in _neighbours) {
      if (distanceAt(x + stepX, y + stepY) == distance - 1) {
        return (x + stepX, y + stepY);
      }
    }
    return null;
  }

  /// Aims at the centre of the next cell, which keeps wide bodies off corners.
  Vector2? directionFrom(Vector2 position) {
    final x = position.x.floor();
    final y = position.y.floor();
    final distance = distanceAt(x, y);
    if (distance == _unreachable) return null;
    var nextX = x;
    var nextY = y;
    for (final (stepX, stepY) in _neighbours) {
      if (distance == 0) break;
      if (distanceAt(x + stepX, y + stepY) != distance - 1) continue;
      nextX += stepX;
      nextY += stepY;
      break;
    }
    return Vector2(nextX + 0.5, nextY + 0.5)
      ..sub(position)
      ..normalize();
  }
}
