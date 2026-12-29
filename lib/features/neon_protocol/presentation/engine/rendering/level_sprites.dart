import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/aimed_throw.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/spilt_marbles.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_duster.dart';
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

/// Decides which pictures stand for the people and things in a level. The
/// pictures are reused from frame to frame.
class LevelSprites {
  LevelSprites(this._art)
    : _items = [for (final item in ItemSprite.values) _art.item(item)];

  static const double _itemSize = 0.34;
  static const double _ballSize = 0.2;
  static const double _dusterSize = 0.22;
  static const double _aimDotSize = 0.07;
  static const int _stepsBetweenDots = 3;

  /// Any nearer to the eye they would be in his hair.
  static const int _stepsBeforeTheDots = 8;
  static const double _landingSize = 0.7;
  static const double _signSize = 0.52;
  static const double _signFoot = 0.52;
  static const double _thinnestTurn = 0.16;

  static final double _propWidth = propFrameSize.width / propPixelsPerCell;
  static final double _propHeight = propFrameSize.height / propPixelsPerCell;

  /// How much is left of a prop that stands between the eye and the player,
  /// and over how many cells it fades to that.
  static const double _leftOfAProp = 0.25;
  static const double _fadesOver = 0.4;

  static const double _alarmSize = 0.17;
  static const double _alarmFoot = 0.72;

  /// How high above the floor the mark over an alert hunter reaches.
  static const double alarmTop = _alarmFoot + _alarmSize;

  static const double _throwSeconds = 0.3;
  static const double _throwReach = 0.14;
  static const double _swooshSeconds = 0.16;
  static const double _swooshSize = 0.36;
  static const double _swooshFoot = 0.32;
  static const double _swooshAside = 0.12;
  static const double _nearestSwoosh = 1;
  static const double _burstSeconds = 0.22;
  static const double _starsSize = 0.3;
  static const double _slump = 0.9;
  static const double _headOutOfHisOwnSight = 0.3;

  static const double _hopHeight = 0.05;
  static const double _drawnUpToStrike = 1.08;
  static const double _raisedArmSize = 0.42;
  static const double _stoneSize = 0.09;
  static const double _stoneHeight = 0.42;
  static const double _dustSize = 0.18;
  static const double _sweatSize = 0.2;
  static const double _headHeight = 0.6;
  static const double _leanOnAWall = 0.1;

  static const int _puffsInACloud = 9;
  static const double _puffSize = 0.95;
  static const double _nearestPuff = 1.6;
  static const double _secondsToBillow = 0.35;
  static const double _secondsToThin = 1.5;
  static const double _goldenAngle = 2.4;

  /// A frame leaves room above the head of all but the tallest hunter.
  static const double _hunterFrameHeight = 0.84;

  static final double _cellsPerPixel =
      _hunterFrameHeight / hunterFrameSize.height;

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
  List<_WayOut> _waysOut = const [];

  /// In drawing order. The list is only valid until the next call.
  List<Billboard> inSight(GameWorld world, CameraView camera, double time) {
    if (!identical(world.grid, _grid)) _enter(world);
    _camera = camera;
    _inSight.clear();
    if (_isPlayerInView(world.player)) _addPlayer(world, time);
    for (final hunter in world.hunters) {
      _addHunter(hunter, time);
    }
    for (final pickup in world.pickups) {
      if (!pickup.collected) _addPickup(pickup, time);
    }
    for (final ball in world.balls) {
      _addThrownBall(ball);
    }
    if (world.aimedThrow case final aimed?) _addAim(aimed);
    world.dusters.forEach(_addThrownDuster);
    world.marbles.forEach(_addSpiltMarbles);
    for (final stone in world.stones) {
      _addStone(stone);
    }
    for (final cloud in world.haze.clouds) {
      _addCloud(cloud, time);
    }
    _props.forEach(_addProp);
    for (final wayOut in _waysOut) {
      _addWayOut(wayOut, isOpen: world.isOpen(wayOut.tile));
    }
    return _inSight..sort(Billboard.compareForDrawing);
  }

  void _enter(GameWorld world) {
    final theme = world.level.theme;
    _grid = world.grid;
    _waysOut = _findWaysOut(world.grid);
    _props = SceneDressing.of(world.level, world.grid).props;
    _daylight = Daylight.of(
      world.grid,
      theme,
      lamps: world.level.dressing.lamps,
    );
    _viewDistance = DistanceFog.of(theme).viewDistance;
    _openHaze = GamePalette.haze(theme);
  }

  static List<_WayOut> _findWaysOut(LevelGrid grid) => [
    for (var y = 0; y < grid.height; y++)
      for (var x = 0; x < grid.width; x++)
        if (grid.tileAt(x, y).isWayOut)
          (tile: grid.tileAt(x, y), x: x + 0.5, y: y + 0.5),
  ];

  /// Only an eye that follows the player has him in front of it.
  static bool _isPlayerInView(Player player) =>
      !player.isHiding &&
      !player.isTuckedUnder &&
      player.headOut < _headOutOfHisOwnSight;

  /// With his back to a wall, he stands right up against it.
  void _addPlayer(GameWorld world, double time) {
    final player = world.player;
    final look = WalkerLook.ofPlayer(
      player,
      eyeX: _camera.x,
      eyeY: _camera.y,
      time: time,
    );
    final awayFromWall = player.leaningFrom;
    final lean = awayFromWall == null ? 0.0 : _leanOnAWall;
    final x = player.position.x - (awayFromWall?.x ?? 0) * lean;
    final y = player.position.y - (awayFromWall?.y ?? 0) * lean;
    _addShadow(x, y, Player.radius * 2.6);
    _addWalker(
      look,
      x,
      y,
      sheet: _art.player(WalkerLook.postureOf(player), look.view),
      stretch: _stretchOfThrow(_secondsSinceHisArmWent(player)),
      lift: player.isRunning ? _hopOf(player.bobPhase, Player.stride) : 0,
      isNeverHidden: true,
    );
    if (_secondsSinceHisArmWent(player) < _swooshSeconds) _addSwoosh(player);
    if (player.secondsSinceHurt < _burstSeconds) {
      _addBurst(x, y, player.secondsSinceHurt);
    }
    if (!player.isRunning) return;
    _addDust(x, y, player.heading, player.bobPhase / Player.stride);
    if (world.awareness == Awareness.chased) _addSweat(x, y, time);
  }

  /// No picture of anybody runs, so a runner leaves the ground with every
  /// stride of the walk he has.
  static double _hopOf(double walked, double stride) =>
      _hopHeight * math.sin(walked / stride * math.pi).abs();

  /// A puff from each footfall, which is left behind and thins out.
  void _addDust(double x, double y, double heading, double strides) {
    final sinceFootfall = strides % 1;
    final behind = 0.2 + 0.35 * sinceFootfall;
    final size = _dustSize * (1 - sinceFootfall);
    _addStanding(
      _items[ItemSprite.puff.index],
      x - math.cos(heading) * behind,
      y - math.sin(heading) * behind,
      width: size,
      height: size,
      foot: 0.08 * sinceFootfall,
      isMirrored: strides.floor().isOdd,
    );
  }

  /// Off one side of the head and then the other.
  void _addSweat(double x, double y, double time) {
    final side = (time * 5).floor().isEven ? 1 : -1;
    _addStanding(
      _items[ItemSprite.sweat.index],
      x + _camera.rightX * 0.16 * side,
      y + _camera.rightY * 0.16 * side,
      width: _sweatSize,
      height: _sweatSize,
      foot: _headHeight + 0.03 * math.sin(time * 9),
      isMirrored: side < 0,
    );
  }

  static double _secondsSinceHisArmWent(Player player) =>
      math.min(player.secondsSinceThrow, player.secondsSinceShove);

  /// No picture of him throws or shoves, so he reaches up and comes back
  /// down.
  static double _stretchOfThrow(double secondsSince) {
    if (secondsSince >= _throwSeconds) return 1;
    return 1 + _throwReach * math.sin(secondsSince / _throwSeconds * math.pi);
  }

  /// By his throwing arm. From right behind him it would fill the view.
  void _addSwoosh(Player player) {
    final (aheadX, aheadY) = (math.cos(player.angle), math.sin(player.angle));
    final x = player.position.x + aheadX * 0.2 - aheadY * _swooshAside;
    final y = player.position.y + aheadY * 0.2 + aheadX * _swooshAside;
    if (_camera.depthOf(x, y) < _nearestSwoosh) return;
    _addStanding(
      _items[ItemSprite.swoosh.index],
      x,
      y,
      width: _swooshSize,
      height: _swooshSize,
      foot: _swooshFoot,
      isLit: true,
    );
  }

  void _addHunter(Hunter hunter, double time) {
    final look = WalkerLook.ofHunter(
      hunter,
      eyeX: _camera.x,
      eyeY: _camera.y,
      time: time,
    );
    final (x, y) = (hunter.position.x, hunter.position.y);
    final sheet = _art.hunter(hunter.profile, look.view);
    _addShadow(x, y, Hunter.radius * 2.6);
    if (hunter.isStunned) {
      _addStunned(hunter, look, sheet, time);
    } else if (hunter.isReeling) {
      _addReeling(hunter, look, sheet);
    } else {
      _addWalker(
        look,
        x,
        y,
        sheet: sheet,
        lift: hunter.isRunning ? _hopOf(hunter.walked, Hunter.stride) : 0,
        stretch: hunter.windUp == null ? 1 : _drawnUpToStrike,
      );
    }
    if (hunter.windUp != null) _addRaisedArm(x, y, hunter.facing);
    if (hunter.isRunning) {
      _addDust(x, y, hunter.facing, hunter.walked / Hunter.stride);
    }
    if (_markOver(hunter) case final mark?) _addMark(mark, x, y);
  }

  /// A query while he wonders, and an alarm once he is sure.
  static ItemSprite? _markOver(Hunter hunter) {
    if (hunter.isChasing) return ItemSprite.alarm;
    final wonders = hunter.isAlert || hunter.suspicion > 0;
    return wonders ? ItemSprite.query : null;
  }

  /// No picture of anybody strikes, so he draws himself up under the arc
  /// of what he is about to bring down.
  void _addRaisedArm(double x, double y, double facing) => _addStanding(
    _items[ItemSprite.swoosh.index],
    x + math.cos(facing) * 0.15,
    y + math.sin(facing) * 0.15,
    width: _raisedArmSize,
    height: _raisedArmSize,
    foot: _headHeight,
    isLit: true,
  );

  void _addStone(Stone stone) => _addStanding(
    _items[ItemSprite.stone.index],
    stone.position.x,
    stone.position.y,
    width: _stoneSize,
    height: _stoneSize,
    foot: _stoneHeight,
  );

  /// No picture of him falls over, so he slumps and sways under his stars.
  void _addStunned(Hunter hunter, WalkerLook look, Paint sheet, double time) {
    final sway = math.sin(time * 7) * 0.035;
    final x = hunter.position.x + _camera.rightX * sway;
    final y = hunter.position.y + _camera.rightY * sway;
    _addWalker(look, x, y, sheet: sheet, stretch: _slump);
    _addStanding(
      _items[ItemSprite.stars.index],
      x,
      y,
      width: _starsSize,
      height: _starsSize,
      foot: _alarmFoot * _slump - 0.06 + 0.02 * math.sin(time * 5),
      isMirrored: (time * 6).floor().isOdd,
      glow: 0.6,
      isLit: true,
    );
    if (hunter.stateTime < _burstSeconds) _addBurst(x, y, hunter.stateTime);
  }

  /// Bent back by a shove, with a burst where it landed on him.
  void _addReeling(Hunter hunter, WalkerLook look, Paint sheet) {
    final (x, y) = (hunter.position.x, hunter.position.y);
    final sinceShoved = hunter.profile.reelSeconds - hunter.reelingLeft;
    _addWalker(look, x, y, sheet: sheet, stretch: _slump);
    if (sinceShoved < _burstSeconds) _addBurst(x, y, sinceShoved);
  }

  void _addBurst(double x, double y, double secondsSince) {
    final size = 0.35 + 0.5 * secondsSince / _burstSeconds;
    _addStanding(
      _items[ItemSprite.burst.index],
      x - _camera.forwardX * 0.05,
      y - _camera.forwardY * 0.05,
      width: size,
      height: size,
      foot: 0.45 - size / 2,
      glow: 1,
      isLit: true,
    );
  }

  /// Taller is thinner, as if he were made of rubber.
  void _addWalker(
    WalkerLook look,
    double x,
    double y, {
    required Paint sheet,
    double stretch = 1,
    double lift = 0,
    bool isNeverHidden = false,
  }) {
    final frame = look.frame;
    _addStanding(
      frame,
      x,
      y,
      width: frame.width * _cellsPerPixel / stretch,
      height: frame.height * _cellsPerPixel * stretch,
      foot: lift - look.footRoom * _cellsPerPixel * stretch,
      isMirrored: look.isMirrored,
      sheet: sheet,
      isNeverHidden: isNeverHidden,
    );
  }

  void _addMark(ItemSprite mark, double x, double y) => _addStanding(
    _items[mark.index],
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
    final rest = _grid!.tileAt(x.floor(), y.floor()).isLow
        ? TileType.lowHeight
        : 0.0;
    if (pickup.type == PickupType.ball) {
      _addBall(x, y, height: rest);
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
      foot: rest + 0.13 + 0.025 * math.sin(time * 1.8 + y),
      isMirrored: turn < 0,
      glow: 0.6,
    );
  }

  void _addThrownBall(ThrownBall ball) =>
      _addBall(ball.position.x, ball.position.y, height: ball.height);

  void _addAim(AimedThrow aimed) {
    for (var dot = _stepsBeforeTheDots; dot < aimed.flight.path.length;) {
      final (:x, :y, :height) = aimed.flight.path[dot];
      _addStanding(
        _items[ItemSprite.aimDot.index],
        x,
        y,
        width: _aimDotSize,
        height: _aimDotSize,
        foot: height - _aimDotSize / 2,
        isLit: true,
      );
      dot += _stepsBetweenDots;
    }
    _addLying(
      ItemSprite.landing,
      aimed.landing.x,
      aimed.landing.y,
      width: _landingSize,
    );
  }

  void _addThrownDuster(ThrownDuster duster) {
    final (x, y) = (duster.position.x, duster.position.y);
    _addShadow(x, y, _dusterSize * (1.2 - 0.5 * math.min(1, duster.height)));
    _addStanding(
      _items[ItemSprite.duster.index],
      x,
      y,
      width: _dusterSize,
      height: _dusterSize,
      foot: duster.height,
    );
  }

  void _addSpiltMarbles(SpiltMarbles spilt) => _addLying(
    ItemSprite.spiltMarbles,
    spilt.position.x,
    spilt.position.y,
    width: SpiltMarbles.radius * 2,
  );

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

  /// Billows out fast, churns, and thins away at the end. The puffs nearest
  /// the eye are left out, or the player would see nothing but white.
  void _addCloud(PowderCloud cloud, double time) {
    final swollen = math.min(1, cloud.age / _secondsToBillow);
    final left = (PowderCloud.seconds - cloud.age) / _secondsToThin;
    final size = _puffSize * swollen * math.min(1, left);
    for (var puff = 0; puff < _puffsInACloud; puff++) {
      final turn = puff * _goldenAngle + math.sin(time * 0.7 + puff) * 0.3;
      final reach = PowderCloud.radius * 0.75 * swollen * (puff % 3) / 2;
      final x = cloud.centre.x + math.cos(turn) * reach;
      final y = cloud.centre.y + math.sin(turn) * reach;
      if (_camera.depthOf(x, y) < _nearestPuff) continue;
      _addStanding(
        _items[ItemSprite.puff.index],
        x,
        y,
        width: size,
        height: size,
        foot: (puff % 4) * 0.12 + 0.03 * math.sin(time * 2 + puff),
        isMirrored: puff.isOdd,
        isLit: true,
      );
    }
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
      opacity: _opacityOfAPropAt(_camera.depthOf(prop.x, prop.y)),
    );
  }

  /// Up close one would fill the view. People and items stay as they are, so
  /// that nobody walks up behind a plant unseen.
  double _opacityOfAPropAt(double depth) {
    final faded = ((_camera.playerDepth - depth) / _fadesOver).clamp(0.0, 1.0);
    return 1 - faded * (1 - _leftOfAProp);
  }

  void _addWayOut(_WayOut wayOut, {required bool isOpen}) {
    final (tile: _, :x, :y) = wayOut;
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
    bool isNeverHidden = false,
    double opacity = 1,
  }) {
    final depth = _camera.depthOf(x, y);
    if (!_isInSight(depth)) return;
    _nextBillboard(x, y)
      ..sheet = sheet
      ..isProp = depthSlack != null
      ..isNeverHidden = isNeverHidden
      ..depthSlack = depthSlack ?? 0
      ..frame = frame
      ..depth = depth
      ..isMirrored = isMirrored
      ..hasBody = true
      ..opacity = opacity
      ..light = isLit ? Daylight.fullLight : _daylight.lightOnWhatStandsAt(x, y)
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
      ..isNeverHidden = false
      ..depthSlack = 0
      ..frame = _items[item.index]
      ..depth = depth
      ..isMirrored = false
      ..hasBody = hasBody
      ..opacity = 1
      ..light = Daylight.fullLight
      ..glow = glow
      ..glowColor = glowColor
      ..lie(
        _camera,
        screenX: _camera.screenXOf(x, y, depth),
        width: width,
      );
  }

  /// Neither behind the eye, cut away, nor lost in the haze.
  bool _isInSight(double depth) =>
      depth >= math.max(nearestDepth, _camera.cut) && depth <= _viewDistance;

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

typedef _WayOut = ({TileType tile, double x, double y});
