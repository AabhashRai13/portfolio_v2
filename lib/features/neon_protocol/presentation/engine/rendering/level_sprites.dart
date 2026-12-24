import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hunter_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/item_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/prop_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/daylight.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/walker_look.dart';
import 'package:vector_math/vector_math.dart';

/// Decides which pictures stand for the people and things in a level. The
/// pictures are reused from frame to frame.
class LevelSprites {
  LevelSprites(this._art)
    : _items = [for (final item in ItemSprite.values) _art.item(item)];

  static const double _itemSize = 0.34;
  static const double _ballSize = 0.2;
  static const double _signSize = 0.52;
  static const double _signFoot = 0.52;
  static const double _thinnestTurn = 0.16;

  static final double _propWidth = propFrameSize.width / propPixelsPerCell;
  static final double _propHeight = propFrameSize.height / propPixelsPerCell;

  static const double _alarmSize = 0.17;
  static const double _alarmFoot = 0.72;

  /// A frame leaves room above the head of all but the tallest hunter.
  static const double _hunterFrameHeight = 0.84;
  static final double _hunterFrameWidth =
      _hunterFrameHeight * hunterFrameSize.aspectRatio;

  final GameArt _art;
  final List<Rect> _items;
  final List<Billboard> _pool = [];
  final List<Billboard> _inSight = [];

  late CameraView _camera;
  late Daylight _daylight;
  late double _viewDistance;
  late Color _openHaze;
  LevelGrid? _grid;
  List<PlacedProp> _props = const [];
  ({double x, double y})? _exit;

  /// In drawing order. The list is only valid until the next call.
  List<Billboard> inSight(GameWorld world, CameraView camera, double time) {
    if (!identical(world.grid, _grid)) _enter(world);
    _camera = camera;
    _inSight.clear();
    if (!world.player.isHiding) _addPlayer(world.player, time);
    for (final hunter in world.hunters) {
      _addHunter(hunter, time);
    }
    for (final pickup in world.pickups) {
      if (!pickup.collected) _addPickup(pickup, time);
    }
    for (final ball in world.balls) {
      _addThrownBall(ball);
    }
    _props.forEach(_addProp);
    _addExit(isOpen: world.isExitOpen);
    return _inSight..sort(Billboard.compareForDrawing);
  }

  void _enter(GameWorld world) {
    final theme = world.level.theme;
    _grid = world.grid;
    _exit = _findExit(world.grid);
    _props = SceneDressing.of(world.level, world.grid).props;
    _daylight = Daylight.of(
      world.grid,
      theme,
      lamps: world.level.dressing.lamps,
    );
    _viewDistance = DistanceFog.of(theme).viewDistance;
    _openHaze = GamePalette.haze(theme);
  }

  static ({double x, double y})? _findExit(LevelGrid grid) {
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        if (grid.tileAt(x, y) == TileType.exit) return (x: x + 0.5, y: y + 0.5);
      }
    }
    return null;
  }

  /// Only an eye that follows the player has him in front of it.
  void _addPlayer(Player player, double time) {
    final look = WalkerLook.ofPlayer(
      player,
      eyeX: _camera.x,
      eyeY: _camera.y,
      time: time,
    );
    _addShadow(player.position.x, player.position.y, Player.radius * 2.6);
    _addWalker(look, player.position, sheet: _art.player(look.view));
  }

  void _addHunter(Hunter hunter, double time) {
    final look = WalkerLook.ofHunter(
      hunter,
      eyeX: _camera.x,
      eyeY: _camera.y,
      time: time,
    );
    final (x, y) = (hunter.position.x, hunter.position.y);
    _addShadow(x, y, Hunter.radius * 2.6);
    _addWalker(
      look,
      hunter.position,
      sheet: _art.hunter(hunter.profile, look.view),
    );
    if (hunter.isAlert) _addAlarm(x, y);
  }

  void _addWalker(WalkerLook look, Vector2 at, {required Paint sheet}) =>
      _addStanding(
        look.frame,
        at.x,
        at.y,
        width: _hunterFrameWidth,
        height: _hunterFrameHeight,
        foot: -hunterFootRoom * _hunterFrameHeight,
        isMirrored: look.isMirrored,
        sheet: sheet,
      );

  void _addAlarm(double x, double y) => _addStanding(
    _items[ItemSprite.alarm.index],
    x,
    y,
    width: _alarmSize,
    height: _alarmSize,
    foot: _alarmFoot,
    glow: 1,
    isLit: true,
  );

  void _addPickup(Pickup pickup, double time) {
    final (x, y) = (pickup.position.x, pickup.position.y);
    if (pickup.type == PickupType.ball) {
      _addBall(x, y, height: 0);
      _addFloorLight(x, y, 0.7, SchoolColors.itemLight, 0.25);
      return;
    }
    final turn = math.cos(time * 1.3 + x);
    _addShadow(x, y, _itemSize * 0.9);
    _addFloorLight(x, y, 1.1, SchoolColors.itemLight, 0.4);
    _addStanding(
      _items[ItemSprite.of(pickup.type).index],
      x,
      y,
      width: _itemSize * math.max(_thinnestTurn, turn.abs()),
      height: _itemSize,
      foot: 0.13 + 0.025 * math.sin(time * 1.8 + y),
      isMirrored: turn < 0,
      glow: 0.6,
    );
  }

  void _addThrownBall(ThrownBall ball) =>
      _addBall(ball.position.x, ball.position.y, height: ball.height);

  void _addBall(double x, double y, {required double height}) {
    _addShadow(x, y, _ballSize * (1.2 - 0.5 * math.min(1, height)));
    _addStanding(
      _items[ItemSprite.ball.index],
      x,
      y,
      width: _ballSize,
      height: _ballSize,
      foot: height,
    );
  }

  void _addProp(PlacedProp prop) {
    final sprite = PropSprite.of(prop.kind);
    if (sprite.shadowWidth > 0) _addShadow(prop.x, prop.y, sprite.shadowWidth);
    _addStanding(
      sprite.frame,
      prop.x,
      prop.y,
      width: _propWidth,
      height: _propHeight,
      depthSlack: sprite.depthSlack,
    );
  }

  void _addExit({required bool isOpen}) {
    final exit = _exit;
    if (exit == null) return;
    final (:x, :y) = exit;
    if (isOpen) _addFloorLight(x, y, 1.1, SchoolColors.signGreenLight, 0.7);
    final sign = isOpen ? ItemSprite.openExit : ItemSprite.closedExit;
    _addStanding(
      _items[sign.index],
      x,
      y,
      width: _signSize,
      height: _signSize,
      foot: _signFoot,
      glow: isOpen ? 1 : 0,
      isLit: isOpen,
    );
  }

  void _addShadow(double x, double y, double width) =>
      _addLying(ItemSprite.shadow, x, y, width: width);

  void _addFloorLight(
    double x,
    double y,
    double width,
    Color color,
    double strength,
  ) => _addLying(
    ItemSprite.glow,
    x,
    y,
    width: width,
    hasBody: false,
    glow: strength,
    glowColor: color,
  );

  /// What stands in the dark is drawn a little brighter than the walls around
  /// it, so that nobody has to be guessed at.
  void _addStanding(
    Rect frame,
    double x,
    double y, {
    required double width,
    required double height,
    double foot = 0,
    bool isMirrored = false,
    double glow = 0,
    bool isLit = false,
    double? depthSlack,
    Paint? sheet,
  }) {
    final depth = _camera.depthOf(x, y);
    if (!_isInSight(depth)) return;
    _nextBillboard(x, y)
      ..sheet = sheet
      ..isProp = depthSlack != null
      ..depthSlack = depthSlack ?? 0
      ..frame = frame
      ..depth = depth
      ..isMirrored = isMirrored
      ..hasBody = true
      ..daylight = isLit ? 1 : math.sqrt(_daylight.brightnessAt(x, y))
      ..glow = glow
      ..glowColor = SchoolColors.white
      ..stand(
        _camera,
        screenX: _camera.screenXOf(x, y, depth),
        width: width,
        height: height,
        foot: foot,
      );
  }

  void _addLying(
    ItemSprite item,
    double x,
    double y, {
    required double width,
    bool hasBody = true,
    double glow = 0,
    Color glowColor = SchoolColors.white,
  }) {
    final depth = _camera.depthOf(x, y);
    if (!_isInSight(depth)) return;
    _nextBillboard(x, y)
      ..sheet = null
      ..isProp = false
      ..depthSlack = 0
      ..frame = _items[item.index]
      ..depth = depth
      ..isMirrored = false
      ..hasBody = hasBody
      ..daylight = 1
      ..glow = glow
      ..glowColor = glowColor
      ..lie(
        _camera,
        screenX: _camera.screenXOf(x, y, depth),
        width: width,
      );
  }

  /// Neither behind the player nor lost in the haze.
  bool _isInSight(double depth) =>
      depth >= nearestDepth && depth <= _viewDistance;

  Billboard _nextBillboard(double x, double y) {
    if (_inSight.length == _pool.length) _pool.add(Billboard());
    final next = _pool[_inSight.length];
    _inSight.add(next);
    return next
      ..haze = _grid!.isRoofed(x.floor(), y.floor())
          ? GamePalette.indoorHaze
          : _openHaze;
  }
}
