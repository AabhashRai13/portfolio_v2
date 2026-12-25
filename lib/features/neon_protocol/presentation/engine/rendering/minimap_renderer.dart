import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// A map in the corner that keeps the player in its middle and fills in as
/// they explore.
class MinimapRenderer {
  static const double _sight = 6;

  /// How many cells the map shows on each side of the player.
  static const double _reach = 9;
  static const double _wideExtent = 112;
  static const double _narrowExtent = 88;
  static const double _narrowScreen = 600;
  static const double _margin = 12;
  static const double _edge = 2;
  static const double _cornerMark = 8;

  bool visible = true;

  final Paint _paint = Paint();
  final Path _arrow = Path()
    ..addPolygon(const [
      Offset(1.3, 0),
      Offset(-0.9, 0.85),
      Offset(-0.45, 0),
      Offset(-0.9, -0.85),
    ], true);
  LevelGrid? _grid;
  Uint8List _explored = Uint8List(0);

  /// The explored cells, repainted only when they change.
  Picture? _cells;
  bool _cellsShowOpenExit = false;

  static bool isNarrow(Size screen) => screen.width < _narrowScreen;

  static Rect frameOn(Size screen) {
    final extent = isNarrow(screen) ? _narrowExtent : _wideExtent;
    return Rect.fromLTWH(
      screen.width - extent - _margin,
      _margin,
      extent,
      extent,
    );
  }

  void render(Canvas canvas, Size size, GameWorld world) {
    _explore(world);
    if (!visible) return;
    final frame = frameOn(size);
    final player = world.player.position;
    canvas
      ..drawRect(frame, _paint..color = GamePalette.slate)
      ..drawRect(
        frame.deflate(_edge),
        _paint..color = GamePalette.ink.withValues(alpha: 0.86),
      )
      ..save()
      ..clipRect(frame.deflate(_edge))
      ..translate(frame.center.dx, frame.center.dy)
      ..scale(frame.width / (2 * _reach))
      ..translate(-player.x, -player.y)
      ..drawPicture(_cellsOf(world));
    _drawItems(canvas, world);
    _drawHunters(canvas, world);
    _drawPlayer(canvas, world.player);
    canvas.restore();
    _drawCornerMarks(canvas, frame);
  }

  void _drawCornerMarks(Canvas canvas, Rect frame) {
    _paint.color = GamePalette.pencil;
    for (final corner in [
      frame.topLeft,
      frame.topRight,
      frame.bottomLeft,
      frame.bottomRight,
    ]) {
      final across = corner.dx == frame.left ? 1 : -1;
      final down = corner.dy == frame.top ? 1 : -1;
      canvas
        ..drawRect(
          Rect.fromPoints(
            corner,
            corner.translate(across * _cornerMark, down * _edge),
          ),
          _paint,
        )
        ..drawRect(
          Rect.fromPoints(
            corner,
            corner.translate(across * _edge, down * _cornerMark),
          ),
          _paint,
        );
    }
  }

  bool isExplored(int x, int y) => _explored[y * _grid!.width + x] == 1;

  void _explore(GameWorld world) {
    final grid = world.grid;
    if (!identical(grid, _grid)) {
      _grid = grid;
      _explored = Uint8List(grid.width * grid.height);
      _forgetCells();
    }
    final (centreX, centreY) = (
      world.player.position.x - 0.5,
      world.player.position.y - 0.5,
    );
    final top = math.max(0, (centreY - _sight).ceil());
    final bottom = math.min(grid.height - 1, (centreY + _sight).floor());
    final left = math.max(0, (centreX - _sight).ceil());
    final right = math.min(grid.width - 1, (centreX + _sight).floor());
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final (dx, dy) = (x - centreX, y - centreY);
        if (dx * dx + dy * dy > _sight * _sight) continue;
        if (isExplored(x, y)) continue;
        _explored[y * grid.width + x] = 1;
        _forgetCells();
      }
    }
  }

  void dispose() => _forgetCells();

  void _forgetCells() {
    _cells?.dispose();
    _cells = null;
  }

  Picture _cellsOf(GameWorld world) {
    if (_cellsShowOpenExit != world.isExitOpen) _forgetCells();
    _cellsShowOpenExit = world.isExitOpen;
    return _cells ??= _paintCells(world);
  }

  Picture _paintCells(GameWorld world) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (var y = 0; y < world.grid.height; y++) {
      for (var x = 0; x < world.grid.width; x++) {
        if (!isExplored(x, y)) continue;
        // The overlap hides hairlines between neighbouring cells.
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1.04, 1.04),
          _paint..color = _cellColor(world, world.grid.tileAt(x, y)),
        );
      }
    }
    return recorder.endRecording();
  }

  static Color _cellColor(GameWorld world, TileType tile) => switch (tile) {
    TileType.floor => GamePalette.slate,
    TileType.hedge || TileType.climbingFrame => const Color(0xFF5E7F55),
    TileType.locker ||
    TileType.playhouse ||
    TileType.bush => const Color(0xFF5E8DB8),
    TileType.table => const Color(0xFF8F7550),
    TileType.cabinet => const Color(0xFFA89878),
    TileType.hatch => const Color(0xFFD08A4E),
    TileType.door => GamePalette.pencil,
    TileType.exit =>
      world.isExitOpen ? GamePalette.exitGreen : GamePalette.slateLight,
    _ => GamePalette.chalkDim,
  };

  void _drawItems(Canvas canvas, GameWorld world) {
    for (final pickup in world.pickups) {
      if (pickup.collected || pickup.type == PickupType.ball) continue;
      final (x, y) = (pickup.position.x, pickup.position.y);
      if (!isExplored(x.floor(), y.floor())) continue;
      canvas.drawCircle(Offset(x, y), 0.55, _paint..color = GamePalette.pencil);
    }
  }

  void _drawHunters(Canvas canvas, GameWorld world) {
    _paint.color = GamePalette.alarm;
    for (final hunter in world.hunters) {
      if (world.isAwareOf(hunter)) _drawHunter(canvas, hunter);
    }
  }

  void _drawHunter(Canvas canvas, Hunter hunter) => canvas
    ..save()
    ..translate(hunter.position.x, hunter.position.y)
    ..rotate(hunter.facing)
    ..drawPath(_arrow, _paint)
    ..restore();

  void _drawPlayer(Canvas canvas, Player player) {
    canvas
      ..save()
      ..translate(player.position.x, player.position.y)
      ..rotate(player.angle)
      ..drawPath(
        _arrow,
        _paint..color = GamePalette.chalk,
      )
      ..restore();
  }
}
