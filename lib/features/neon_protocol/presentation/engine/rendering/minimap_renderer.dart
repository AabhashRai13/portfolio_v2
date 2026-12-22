import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';

/// A map in the corner that fills in as the player explores.
class MinimapRenderer {
  static const double _sight = 6;
  static const double _wideExtent = 140;
  static const double _narrowExtent = 100;
  static const double _narrowScreen = 600;
  static const double _margin = 12;

  bool visible = true;

  final Paint _paint = Paint();
  final Paint _border = Paint()
    ..style = PaintingStyle.stroke
    ..color = NeonPalette.steelEdge.withValues(alpha: 0.35);
  final Path _playerArrow = Path()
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
  bool _cellsShowUnlocked = false;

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
    final grid = world.grid;
    final frame = frameOn(size);
    final extent = frame.width;
    final cell = extent / math.max(grid.width, grid.height);
    canvas
      ..drawRect(
        frame,
        _paint..color = NeonPalette.recess.withValues(alpha: 0.62),
      )
      ..drawRect(frame, _border)
      ..save()
      ..translate(
        frame.left + (extent - grid.width * cell) / 2,
        frame.top + (extent - grid.height * cell) / 2,
      )
      ..scale(cell)
      ..drawPicture(_cellsOf(world));
    _drawEnergyCells(canvas, world);
    _drawPlayer(canvas, world.player);
    canvas.restore();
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
    if (_cellsShowUnlocked != world.isExtractionUnlocked) _forgetCells();
    _cellsShowUnlocked = world.isExtractionUnlocked;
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
    TileType.floor => NeonPalette.steelShadow,
    TileType.steelWall || TileType.serverWall => NeonPalette.steel,
    TileType.neonWall => NeonPalette.cyanDim,
    TileType.hazardWall => NeonPalette.redDim,
    TileType.shieldCharger => NeonPalette.cyanCore,
    TileType.door => NeonPalette.amber,
    TileType.extraction =>
      world.isExtractionUnlocked ? NeonPalette.cyan : NeonPalette.red,
  };

  void _drawEnergyCells(Canvas canvas, GameWorld world) {
    for (final pickup in world.pickups) {
      if (pickup.collected || pickup.type != PickupType.energyCell) continue;
      final (x, y) = (pickup.position.x, pickup.position.y);
      if (!isExplored(x.floor(), y.floor())) continue;
      canvas.drawCircle(Offset(x, y), 0.55, _paint..color = NeonPalette.cyan);
    }
  }

  void _drawPlayer(Canvas canvas, Player player) {
    canvas
      ..save()
      ..translate(player.position.x, player.position.y)
      ..rotate(player.angle)
      ..drawPath(
        _playerArrow,
        _paint..color = NeonPalette.white,
      )
      ..restore();
  }
}
