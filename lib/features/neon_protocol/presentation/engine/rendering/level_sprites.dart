import 'dart:math' as math;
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
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/robot_look.dart';

/// Decides which pictures stand for the things in a level. The pictures are
/// reused from frame to frame.
class LevelSprites {
  LevelSprites(GameArt art)
    : _items = [for (final item in ItemSprite.values) art.item(item)];

  static const double _itemHeight = 0.36;
  static const double _weaponHeight = 0.5;
  static const double _thinnestTurn = 0.1;
  static const double _hitFlashSeconds = 0.12;
  static const double _livingAura = 0.3;
  static const double _boltHeight = 0.5;
  static const int _boltTrail = 4;
  static const int _hoops = 3;

  static final List<List<Rect>> _robots = [
    for (final type in EnemyType.values)
      [for (final pose in RobotPose.values) robotFrame(type, pose)],
  ];

  final List<Rect> _items;
  final List<Billboard> _pool = [];
  final List<Billboard> _inSight = [];
  final Expando<_LastHit> _lastHits = Expando();

  late CameraView _camera;
  LevelGrid? _searchedGrid;
  ({double x, double y})? _extraction;

  /// In drawing order. The list is only valid until the next call.
  List<Billboard> inSight(GameWorld world, CameraView camera, double time) {
    _camera = camera;
    _inSight.clear();
    for (final enemy in world.enemies) {
      _addRobot(enemy, time);
    }
    for (final pickup in world.pickups) {
      if (!pickup.collected) _addPickup(pickup, time);
    }
    for (final bolt in world.bolts) {
      _addBolt(bolt, time);
    }
    _addExtractionBeam(world, time);
    return _inSight..sort(Billboard.compareForDrawing);
  }

  void _addRobot(Enemy enemy, double time) {
    if (!_isInSight(enemy.position.x, enemy.position.y)) return;
    final look = RobotLook.of(enemy, time: time);
    final size = _robotSize(enemy.type) * look.size;
    final x = enemy.position.x + _camera.rightX * look.shift;
    final y = enemy.position.y + _camera.rightY * look.shift;
    _addShadow(x, y, enemy.radius * 2.6);
    _addStanding(
      _robots[enemy.type.index][look.pose.index],
      x,
      y,
      width: size,
      height: size,
      foot: look.lift,
      isMirrored: look.isMirrored,
      light: look.light * _lampsTurnedToPlayer(enemy),
      heat: math.max(look.heat, _hitHeat(enemy, time)),
    );
    final aura = enemy.canBeHit ? _livingAura : 0;
    _addGlow(
      x,
      y,
      centre: _coreHeight(enemy.type),
      size: 0.45 + look.charge * 0.7,
      color: NeonPalette.robotLight(enemy.type),
      light: aura + look.charge * (0.95 - aura),
    );
  }

  /// A robot shows its lamps to whoever it is facing.
  double _lampsTurnedToPlayer(Enemy enemy) {
    if (!enemy.canBeHit) return 1;
    final toEyeX = _camera.x - enemy.position.x;
    final toEyeY = _camera.y - enemy.position.y;
    final distance = math.sqrt(toEyeX * toEyeX + toEyeY * toEyeY);
    if (distance == 0) return 1;
    final towardsEye =
        (toEyeX * math.cos(enemy.facing) + toEyeY * math.sin(enemy.facing)) /
        distance;
    return (0.7 + towardsEye * 0.6).clamp(0.35, 1);
  }

  /// Even a hit too light to stagger a robot must be seen to land. A killing
  /// one shows in the break-up, which this flash would only wash out.
  double _hitHeat(Enemy enemy, double time) {
    if (!enemy.canBeHit) return 0;
    final last = _lastHits[enemy] ??= _LastHit(enemy.health);
    if (enemy.health < last.healthLeft) {
      last
        ..healthLeft = enemy.health
        ..time = time;
    }
    return math.max(0, 0.6 * (1 - (time - last.time) / _hitFlashSeconds));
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

  void _addPickup(Pickup pickup, double time) {
    final x = pickup.position.x;
    final y = pickup.position.y;
    if (!_isInSight(x, y)) return;
    final isWeapon =
        pickup.type == PickupType.arcRepeater ||
        pickup.type == PickupType.railLance;
    final size = isWeapon ? _weaponHeight : _itemHeight;
    final turn = math.cos(time * 1.7 + x);
    _addShadow(x, y, size * 0.9);
    _addFloorLight(x, y, 1.1, NeonPalette.pickupLight(pickup.type));
    _addStanding(
      _items[pickupSprite(pickup.type).index],
      x,
      y,
      width: size * math.max(_thinnestTurn, turn.abs()),
      height: size,
      foot: 0.16 + 0.035 * math.sin(time * 2.2 + y),
      isMirrored: turn < 0,
    );
  }

  void _addBolt(EnergyBolt bolt, double time) {
    final x = bolt.position.x;
    final y = bolt.position.y;
    final flicker = 0.34 + 0.05 * math.sin(time * 50);
    _addFloorLight(x, y, 1.3, NeonPalette.amber);
    _addStanding(
      _items[ItemSprite.bolt.index],
      x,
      y,
      width: flicker,
      height: flicker,
      foot: _boltHeight - flicker / 2,
      hasBody: false,
    );
    for (var puff = 1; puff <= _boltTrail; puff++) {
      _addGlow(
        x - bolt.velocity.x * 0.02 * puff,
        y - bolt.velocity.y * 0.02 * puff,
        centre: _boltHeight,
        size: 0.26 - 0.04 * puff,
        color: NeonPalette.amber,
        light: 0.6 - 0.11 * puff,
      );
    }
  }

  void _addExtractionBeam(GameWorld world, double time) {
    final extraction = _extractionIn(world.grid);
    if (extraction == null) return;
    final (:x, :y) = extraction;
    if (!_isInSight(x, y)) return;
    final color = world.isExtractionUnlocked
        ? NeonPalette.cyan
        : NeonPalette.red;
    _addFloorLight(x, y, 2.4, color);
    _addStanding(
      _items[ItemSprite.beam.index],
      x,
      y,
      width: 0.7,
      height: 1,
      hasBody: false,
      light: 0.8 + 0.12 * math.sin(time * 3),
      lightColor: color,
    );
    for (var hoop = 0; hoop < _hoops; hoop++) {
      final rise = (time * 0.3 + hoop / _hoops) % 1;
      _addLying(
        _items[ItemSprite.hoop.index],
        x,
        y,
        width: 0.8,
        rise: rise,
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

  void _addShadow(double x, double y, double width) => _addLying(
    _items[ItemSprite.shadow.index],
    x,
    y,
    width: width,
    light: 0,
  );

  void _addFloorLight(double x, double y, double width, Color color) =>
      _addLying(
        _items[ItemSprite.glow.index],
        x,
        y,
        width: width,
        hasBody: false,
        light: 0.45,
        lightColor: color,
      );

  void _addGlow(
    double x,
    double y, {
    required double centre,
    required double size,
    required Color color,
    required double light,
  }) => _addStanding(
    _items[ItemSprite.glow.index],
    x,
    y,
    width: size,
    height: size,
    foot: centre - size / 2,
    hasBody: false,
    light: light,
    lightColor: color,
    nudge: 0.02,
  );

  void _addStanding(
    Rect frame,
    double x,
    double y, {
    required double width,
    required double height,
    double foot = 0,
    bool isMirrored = false,
    bool hasBody = true,
    double light = 1,
    Color lightColor = NeonPalette.white,
    double heat = 0,
    double nudge = 0,
  }) {
    final depth = _camera.depthOf(x, y);
    if (!isDepthInSight(depth) || !hasBody && light <= 0) return;
    _nextBillboard()
      ..frame = frame
      ..depth = depth
      ..isMirrored = isMirrored
      ..hasBody = hasBody
      ..light = light
      ..lightColor = lightColor
      ..heat = heat
      ..nudge = nudge
      ..stand(
        _camera,
        screenX: _camera.screenXOf(x, y, depth),
        width: width,
        height: height,
        foot: foot,
      );
  }

  void _addLying(
    Rect frame,
    double x,
    double y, {
    required double width,
    required double light,
    double rise = 0,
    bool hasBody = true,
    Color lightColor = NeonPalette.white,
  }) {
    final depth = _camera.depthOf(x, y);
    if (!isDepthInSight(depth) || !hasBody && light <= 0) return;
    _nextBillboard()
      ..frame = frame
      ..depth = depth
      ..isMirrored = false
      ..hasBody = hasBody
      ..light = light
      ..lightColor = lightColor
      ..heat = 0
      ..nudge = 0
      ..lie(
        _camera,
        screenX: _camera.screenXOf(x, y, depth),
        width: width,
        rise: rise,
      );
  }

  bool _isInSight(double x, double y) => isDepthInSight(_camera.depthOf(x, y));

  Billboard _nextBillboard() {
    if (_inSight.length == _pool.length) _pool.add(Billboard());
    final next = _pool[_inSight.length];
    _inSight.add(next);
    return next;
  }
}

class _LastHit {
  _LastHit(this.healthLeft);

  double healthLeft;
  double time = double.negativeInfinity;
}
