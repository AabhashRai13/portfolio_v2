import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/energy_bolt.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/robot_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/robot_look.dart';

/// The stretches of columns from [first] up to [last] where no wall stands in
/// front of a sprite.
List<({int start, int end})> visibleRuns({
  required Float32List depth,
  required int first,
  required int last,
  required double spriteDepth,
}) {
  final runs = <({int start, int end})>[];
  int? start;
  for (var column = first; column < last; column++) {
    final isVisible = depth[column] > spriteDepth;
    if (isVisible) {
      start ??= column;
    } else if (start != null) {
      runs.add((start: start, end: column));
      start = null;
    }
  }
  if (start != null) runs.add((start: start, end: last));
  return runs;
}

/// Draws the robots, items, bolts and extraction beam, cut off where walls
/// hide them.
class SpriteRenderer {
  SpriteRenderer(this._art);

  static const double _itemHeight = 0.36;
  static const double _weaponHeight = 0.5;
  static const double _thinnestTurn = 0.1;
  static const double _hitFlashSeconds = 0.12;
  static const double _livingAura = 0.3;
  static const double _boltHeight = 0.5;
  static const int _boltTrail = 4;
  static const int _hoops = 3;

  final GameArt _art;
  final QuadBatch _bodies = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _lights = QuadBatch(RenderDetail.high.rayCount);
  final Expando<({double health, double hitAt})> _lastSeen = Expando();

  LevelGrid? _searchedGrid;
  ({double x, double y})? _extraction;

  void render(
    Canvas canvas,
    Size size,
    GameWorld world,
    CameraView camera,
    Float32List depth,
    int columns,
    double time,
  ) {
    final fog = NeonPalette.fog(world.level.theme);
    final columnWidth = size.width / columns;
    final placed = [
      for (final billboard in _billboards(world, camera, time))
        ?billboard.placeIn(camera),
    ]..sort((a, b) => a.compareTo(b));
    for (final sprite in placed) {
      final runs = _runsOf(sprite, depth, columns, columnWidth);
      if (runs.isEmpty) continue;
      _drawBody(canvas, sprite, runs, columnWidth, fog);
      _drawLight(canvas, sprite, runs, columnWidth);
    }
  }

  static List<({int start, int end})> _runsOf(
    PlacedBillboard sprite,
    Float32List depth,
    int columns,
    double columnWidth,
  ) => visibleRuns(
    depth: depth,
    first: math.max(0, (sprite.area.left / columnWidth).floor()),
    last: math.min(columns, (sprite.area.right / columnWidth).ceil()),
    spriteDepth: sprite.depth,
  );

  void _drawBody(
    Canvas canvas,
    PlacedBillboard sprite,
    List<({int start, int end})> runs,
    double columnWidth,
    Color fog,
  ) {
    if (!sprite.billboard.hasBody) return;
    _addRuns(_bodies, sprite, runs, columnWidth, sprite.bodyTint(fog));
    _bodies.draw(
      canvas,
      _art.sprites(isShrunk: _isShrunk(sprite)),
      colorBlend: BlendMode.dstATop,
    );
  }

  void _drawLight(
    Canvas canvas,
    PlacedBillboard sprite,
    List<({int start, int end})> runs,
    double columnWidth,
  ) {
    if (sprite.billboard.light <= 0) return;
    _addRuns(_lights, sprite, runs, columnWidth, sprite.lightTint);
    _lights.draw(canvas, _art.spriteGlow(isShrunk: _isShrunk(sprite)));
  }

  static bool _isShrunk(PlacedBillboard sprite) =>
      sprite.area.height < sprite.billboard.frame.height;

  static void _addRuns(
    QuadBatch batch,
    PlacedBillboard sprite,
    List<({int start, int end})> runs,
    double columnWidth,
    int color,
  ) {
    final area = sprite.area;
    final frame = sprite.billboard.frame;
    double textureAt(double x) {
      final along = (x - area.left) / area.width * frame.width;
      return sprite.billboard.isMirrored
          ? frame.right - along
          : frame.left + along;
    }

    for (final run in runs) {
      final left = math.max(area.left, run.start * columnWidth);
      final right = math.min(area.right, run.end * columnWidth);
      batch.add(
        left,
        area.top,
        right,
        area.bottom,
        u0: textureAt(left),
        v0: frame.top,
        u1: textureAt(right),
        v1: frame.bottom,
        color: color,
      );
    }
  }

  Iterable<Billboard> _billboards(
    GameWorld world,
    CameraView camera,
    double time,
  ) sync* {
    for (final enemy in world.enemies) {
      yield* _robot(enemy, camera, time);
    }
    for (final pickup in world.pickups) {
      if (!pickup.collected) yield* _pickup(pickup, time);
    }
    for (final bolt in world.bolts) {
      yield* _bolt(bolt, time);
    }
    yield* _extractionBeam(world, time);
  }

  Iterable<Billboard> _robot(
    Enemy enemy,
    CameraView camera,
    double time,
  ) sync* {
    final look = RobotLook.of(enemy, time: time);
    final size = _robotSize(enemy.type) * look.size;
    final x = enemy.position.x + camera.rightX * look.shift;
    final y = enemy.position.y + camera.rightY * look.shift;
    yield _shadow(x, y, enemy.radius * 2.6);
    yield Billboard(
      x: x,
      y: y,
      frame: robotFrame(enemy.type, look.pose),
      width: size,
      height: size,
      bottom: look.lift,
      isMirrored: look.isMirrored,
      light: look.light * _lampsTurnedTo(camera, enemy),
      heat: math.max(look.heat, _hitHeat(enemy, time)),
    );
    final aura = enemy.canBeHit ? _livingAura : 0;
    yield _glow(
      x,
      y,
      centre: _coreHeight(enemy.type),
      size: 0.45 + look.charge * 0.7,
      color: NeonPalette.robotLight(enemy.type),
      light: aura + look.charge * (0.95 - aura),
    );
  }

  /// A robot shows its lamps to whoever it is facing.
  static double _lampsTurnedTo(CameraView camera, Enemy enemy) {
    if (!enemy.canBeHit) return 1;
    final toEyeX = camera.x - enemy.position.x;
    final toEyeY = camera.y - enemy.position.y;
    final distance = math.sqrt(toEyeX * toEyeX + toEyeY * toEyeY);
    if (distance == 0) return 1;
    final towardsEye =
        (toEyeX * math.cos(enemy.facing) + toEyeY * math.sin(enemy.facing)) /
        distance;
    return (0.7 + towardsEye * 0.6).clamp(0.35, 1);
  }

  /// Even a hit too light to stagger a robot must be seen to land.
  double _hitHeat(Enemy enemy, double time) {
    final seen = _lastSeen[enemy];
    final isHit = seen != null && enemy.health < seen.health;
    final hitAt = isHit ? time : seen?.hitAt ?? double.negativeInfinity;
    _lastSeen[enemy] = (health: enemy.health, hitAt: hitAt);
    return math.max(0, 0.6 * (1 - (time - hitAt) / _hitFlashSeconds));
  }

  static double _robotSize(EnemyType type) => switch (type) {
    EnemyType.scout => 0.78,
    EnemyType.guardian => 0.95,
    EnemyType.sentinel => 0.9,
  };

  static double _coreHeight(EnemyType type) => switch (type) {
    EnemyType.scout => 0.36,
    EnemyType.guardian => 0.48,
    EnemyType.sentinel => 0.55,
  };

  Iterable<Billboard> _pickup(Pickup pickup, double time) sync* {
    final (x, y) = (pickup.position.x, pickup.position.y);
    final isWeapon =
        pickup.type == PickupType.arcRepeater ||
        pickup.type == PickupType.railLance;
    final size = isWeapon ? _weaponHeight : _itemHeight;
    final turn = math.cos(time * 1.7 + x);
    yield _shadow(x, y, size * 0.9);
    yield _floorLight(x, y, 1.1, NeonPalette.pickupLight(pickup.type));
    yield Billboard(
      x: x,
      y: y,
      frame: _art.item(pickupSprite(pickup.type)),
      width: size * math.max(_thinnestTurn, turn.abs()),
      height: size,
      bottom: 0.16 + 0.035 * math.sin(time * 2.2 + y),
      isMirrored: turn < 0,
    );
  }

  Iterable<Billboard> _bolt(EnergyBolt bolt, double time) sync* {
    yield _floorLight(
      bolt.position.x,
      bolt.position.y,
      1.3,
      NeonPalette.amber,
    );
    final flicker = 0.34 + 0.05 * math.sin(time * 50);
    yield Billboard(
      x: bolt.position.x,
      y: bolt.position.y,
      frame: _art.item(ItemSprite.bolt),
      width: flicker,
      height: flicker,
      bottom: _boltHeight - flicker / 2,
      hasBody: false,
    );
    for (var puff = 1; puff <= _boltTrail; puff++) {
      yield _glow(
        bolt.position.x - bolt.velocity.x * 0.02 * puff,
        bolt.position.y - bolt.velocity.y * 0.02 * puff,
        centre: _boltHeight,
        size: 0.26 - 0.04 * puff,
        color: NeonPalette.amber,
        light: 0.6 - 0.11 * puff,
      );
    }
  }

  Iterable<Billboard> _extractionBeam(GameWorld world, double time) sync* {
    final extraction = _extractionIn(world.grid);
    if (extraction == null) return;
    final (:x, :y) = extraction;
    final color = world.isExtractionUnlocked
        ? NeonPalette.cyan
        : NeonPalette.red;
    yield _floorLight(x, y, 2.4, color);
    yield Billboard(
      x: x,
      y: y,
      frame: _art.item(ItemSprite.beam),
      width: 0.7,
      height: 1,
      hasBody: false,
      light: 0.8 + 0.12 * math.sin(time * 3),
      lightColor: color,
    );
    for (var hoop = 0; hoop < _hoops; hoop++) {
      final rise = (time * 0.3 + hoop / _hoops) % 1;
      yield Billboard(
        x: x,
        y: y,
        frame: _art.item(ItemSprite.hoop),
        width: 0.8,
        bottom: rise,
        isFlat: true,
        hasBody: false,
        light: math.sin(rise * math.pi),
        lightColor: color,
      );
    }
  }

  ({double x, double y})? _extractionIn(LevelGrid grid) {
    if (!identical(grid, _searchedGrid)) {
      _searchedGrid = grid;
      _extraction = _findExtraction(grid);
    }
    return _extraction;
  }

  static ({double x, double y})? _findExtraction(LevelGrid grid) {
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        if (grid.tileAt(x, y) == TileType.extraction) {
          return (x: x + 0.5, y: y + 0.5);
        }
      }
    }
    return null;
  }

  Billboard _shadow(double x, double y, double width) => Billboard(
    x: x,
    y: y,
    frame: _art.item(ItemSprite.shadow),
    width: width,
    isFlat: true,
    light: 0,
  );

  Billboard _floorLight(double x, double y, double width, Color color) =>
      Billboard(
        x: x,
        y: y,
        frame: _art.item(ItemSprite.glow),
        width: width,
        isFlat: true,
        hasBody: false,
        light: 0.45,
        lightColor: color,
      );

  Billboard _glow(
    double x,
    double y, {
    required double centre,
    required double size,
    required Color color,
    required double light,
  }) => Billboard(
    x: x,
    y: y,
    frame: _art.item(ItemSprite.glow),
    width: size,
    height: size,
    bottom: centre - size / 2,
    hasBody: false,
    light: light,
    lightColor: color,
    nudge: 0.02,
  );
}
