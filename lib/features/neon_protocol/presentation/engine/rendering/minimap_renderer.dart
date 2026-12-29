import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// A map in the corner that keeps the player in its middle, turns with him
/// and fills in as he explores. It shows how far his noise carries, where
/// whoever he knows to be about is looking and which way he has to go.
class MinimapRenderer {
  static const double _sight = 6;

  /// How many lines mark out what somebody sees, and how much of his sight
  /// the map has room for.
  static const int _linesOfSight = 9;
  static const double _furthestSightShown = 7;
  static const double _secondsOfARipple = 0.7;
  static const int _mostRipples = 6;

  /// How many cells the map shows on each side of the player.
  static const double _reach = 8;
  static const double _wideExtent = 156;
  static const double _lowExtent = 112;
  static const double _narrowExtent = 96;
  static const double _narrowScreen = 600;
  static const double _lowScreen = 440;

  /// For how long the map remembers where somebody was last known to be.
  static const double _secondsRemembered = 6;

  /// How far from the rim what lies beyond it is marked.
  static const double _rimInset = 9;
  static const double _margin = 12;
  static const double _edge = 2;
  static const double _cornerMark = 8;

  bool visible = true;

  final Paint _paint = Paint();
  final Paint _ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.26;
  final Paint _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.22;
  final Path _cone = Path();
  final RayHit _hit = RayHit();
  final List<_Ripple> _ripples = [];
  final Path _arrow = Path()
    ..addPolygon(const [
      Offset(1.3, 0),
      Offset(-0.9, 0.85),
      Offset(-0.45, 0),
      Offset(-0.9, -0.85),
    ], true);
  final Map<Hunter, _Sighting> _lastKnown = {};
  LevelGrid? _grid;
  Uint8List _explored = Uint8List(0);

  /// The explored cells, repainted only when they change.
  Picture? _cells;
  (bool, bool) _cellsShowOpen = (false, false);

  static bool isNarrow(Size screen) => screen.width < _narrowScreen;

  static Rect frameOn(Size screen) {
    final extent = isNarrow(screen)
        ? _narrowExtent
        : (screen.height < _lowScreen ? _lowExtent : _wideExtent);
    return Rect.fromLTWH(
      screen.width - extent - _margin,
      _margin,
      extent,
      extent,
    );
  }

  /// North stays at the top where the map [isStill].
  void render(
    Canvas canvas,
    Size size,
    GameWorld world, {
    bool isStill = false,
  }) {
    _explore(world);
    _rememberHunters(world);
    if (!visible) return;
    final frame = frameOn(size);
    final player = world.player.position;
    final turn = isStill ? 0.0 : -math.pi / 2 - world.player.angle;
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
      ..rotate(turn)
      ..translate(-player.x, -player.y)
      ..drawPicture(_cellsOf(world));
    _drawItems(canvas, world);
    _drawNoise(canvas, world);
    _drawHunters(canvas, world);
    _drawPlayer(canvas, world.player);
    canvas.restore();
    _drawCornerMarks(canvas, frame);
    _drawBeyondTheRim(canvas, frame, world, turn);
  }

  /// Whoever he knows of and wherever he is going, where the map does not
  /// reach that far.
  void _drawBeyondTheRim(
    Canvas canvas,
    Rect frame,
    GameWorld world,
    double turn,
  ) {
    Offset? onTheRim(double x, double y) {
      final cell = frame.width / (2 * _reach);
      final away = Offset(
        x - world.player.position.x,
        y - world.player.position.y,
      );
      final turned = Offset(
        away.dx * math.cos(turn) - away.dy * math.sin(turn),
        away.dx * math.sin(turn) + away.dy * math.cos(turn),
      );
      final furthest = math.max(turned.dx.abs(), turned.dy.abs()) * cell;
      if (furthest <= frame.width / 2 - _edge) return null;
      final room = frame.width / 2 - _rimInset;
      return frame.center + turned * cell * (room / furthest);
    }

    for (final hunter in world.hunters.where(world.isAwareOf)) {
      final place = onTheRim(hunter.position.x, hunter.position.y);
      if (place == null) continue;
      canvas
        ..drawCircle(place, 4.5, _paint..color = GamePalette.ink)
        ..drawCircle(place, 3.5, _paint..color = _colorOf(hunter));
    }
    if (_whereNext(world) case (final x, final y)) {
      if (onTheRim(x, y) case final place?) {
        _drawPointer(canvas, place, from: frame.center);
      }
    }
  }

  void _drawPointer(Canvas canvas, Offset place, {required Offset from}) =>
      canvas
        ..save()
        ..translate(place.dx, place.dy)
        ..rotate((place - from).direction)
        ..scale(7)
        ..drawPath(
          _arrow,
          _paint..color = GamePalette.ink,
        )
        ..scale(0.8)
        ..drawPath(_arrow, _paint..color = GamePalette.pencil)
        ..restore();

  /// The thing itself once he has been near it, and until then only the room
  /// that it is in.
  (double, double)? _whereNext(GameWorld world) {
    final goal = world.nextGoal;
    if (goal == null) return null;
    final area = world.level.areaAt(goal.x, goal.y);
    if (isExplored(goal.x, goal.y) || area == null) {
      return (goal.x + 0.5, goal.y + 0.5);
    }
    return (
      (area.left + area.right + 1) / 2,
      (area.top + area.bottom + 1) / 2,
    );
  }

  void _rememberHunters(GameWorld world) {
    for (final hunter in world.hunters) {
      if (!world.isAwareOf(hunter)) continue;
      _lastKnown[hunter] = (
        x: hunter.position.x,
        y: hunter.position.y,
        facing: hunter.facing,
        at: world.elapsed,
      );
    }
    _lastKnown.removeWhere(
      (hunter, seen) =>
          !world.hunters.contains(hunter) ||
          world.elapsed - seen.at > _secondsRemembered,
    );
  }

  /// A noise other than feet spreads once from where it was made.
  void hear(GameEvent event, {required double at}) {
    if (event.type != GameEventType.noiseMade) return;
    if (_ripples.length == _mostRipples) _ripples.removeAt(0);
    _ripples.add((
      x: event.position.x,
      y: event.position.y,
      reach: event.weight,
      since: at,
    ));
  }

  void forgetNoises() {
    _ripples.clear();
    _lastKnown.clear();
  }

  /// His feet are a ring as wide as they carry, red while somebody is
  /// inside it.
  void _drawNoise(Canvas canvas, GameWorld world) {
    final player = world.player.position;
    final reach = world.footstepReach;
    if (reach > 0 && !world.player.isHiding) {
      final color = world.isOverheard ? GamePalette.alarm : GamePalette.chalk;
      canvas.drawCircle(
        Offset(player.x, player.y),
        reach,
        _ring..color = color.withValues(alpha: 0.8),
      );
    }
    _ripples.removeWhere(
      (ripple) => world.elapsed - ripple.since >= _secondsOfARipple,
    );
    for (final (:x, :y, :reach, :since) in _ripples) {
      final spread = (world.elapsed - since) / _secondsOfARipple;
      canvas.drawCircle(
        Offset(x, y),
        reach * spread,
        _ring..color = GamePalette.pencil.withValues(alpha: 1 - spread),
      );
    }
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
    final open = (world.isExitOpen, world.isBackWayOpen);
    if (_cellsShowOpen != open) _forgetCells();
    _cellsShowOpen = open;
    return _cells ??= _paintCells(world);
  }

  Picture _paintCells(GameWorld world) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (var y = 0; y < world.grid.height; y++) {
      for (var x = 0; x < world.grid.width;) {
        final color = _colorAt(world, x, y);
        var end = x + 1;
        while (end < world.grid.width && _colorAt(world, end, y) == color) {
          end++;
        }
        if (color != null) _paintRun(canvas, y, from: x, to: end, color: color);
        x = end;
      }
    }
    return recorder.endRecording();
  }

  Color? _colorAt(GameWorld world, int x, int y) =>
      isExplored(x, y) ? _cellColor(world, world.grid.tileAt(x, y)) : null;

  /// The overlap hides hairlines between neighbouring runs.
  void _paintRun(
    Canvas canvas,
    int y, {
    required int from,
    required int to,
    required Color color,
  }) => canvas.drawRect(
    Rect.fromLTRB(from.toDouble(), y.toDouble(), to + 0.06, y + 1.06),
    _paint..color = color,
  );

  static const Color _floor = Color(0xFF565B66);

  static Color _cellColor(GameWorld world, TileType tile) => switch (tile) {
    TileType.floor => _floor,
    TileType.hedge || TileType.climbingFrame => const Color(0xFF5E7F55),
    TileType.locker ||
    TileType.playhouse ||
    TileType.bush => const Color(0xFF5E8DB8),
    TileType.table => const Color(0xFF8F7550),
    TileType.cabinet => const Color(0xFFA89878),
    TileType.hatch => const Color(0xFFD08A4E),
    TileType.door => GamePalette.pencil,
    TileType.exit || TileType.sideGate =>
      world.isOpen(tile) ? GamePalette.exitGreen : const Color(0xFF7C7F87),
    _ => GamePalette.chalk,
  };

  void _drawItems(Canvas canvas, GameWorld world) {
    for (final pickup in world.pickups) {
      if (pickup.collected || pickup.type.isForThePocket) continue;
      final (x, y) = (pickup.position.x, pickup.position.y);
      if (!isExplored(x.floor(), y.floor())) continue;
      canvas
        ..drawCircle(Offset(x, y), 0.8, _paint..color = GamePalette.ink)
        ..drawCircle(Offset(x, y), 0.6, _paint..color = GamePalette.pencil);
    }
  }

  void _drawHunters(Canvas canvas, GameWorld world) {
    for (final hunter in world.hunters) {
      if (!world.isAwareOf(hunter)) {
        _drawWhereHeWas(canvas, hunter, world.elapsed);
        continue;
      }
      if (!hunter.isHelpless && !hunter.isFleeing) {
        _drawSight(canvas, world.grid, hunter, _sightColorOf(hunter));
      }
      _drawHunter(canvas, hunter);
    }
  }

  /// Pale for one who goes about his day, yellow for one who has noticed
  /// something and red for one who is coming.
  static Color _sightColorOf(Hunter hunter) {
    if (hunter.isChasing) return GamePalette.alarm;
    if (hunter.isAlert || hunter.suspicion > 0) return GamePalette.pencil;
    return GamePalette.chalk;
  }

  /// What he would see of the floor, as far as the walls let him.
  void _drawSight(Canvas canvas, LevelGrid grid, Hunter hunter, Color color) {
    final (x, y) = (hunter.position.x, hunter.position.y);
    final halfAngle = hunter.profile.sightHalfAngle;
    final range = math.min(hunter.profile.sightRange, _furthestSightShown);
    _cone
      ..reset()
      ..moveTo(x, y);
    for (var line = 0; line < _linesOfSight; line++) {
      final angle =
          hunter.facing -
          halfAngle +
          2 * halfAngle * line / (_linesOfSight - 1);
      final (aheadX, aheadY) = (math.cos(angle), math.sin(angle));
      final isStopped = castRay(
        grid,
        x,
        y,
        aheadX,
        aheadY,
        _hit,
        maxDistance: range,
      );
      final length = isStopped ? _hit.distance : range;
      _cone.lineTo(x + aheadX * length, y + aheadY * length);
    }
    _cone.close();
    canvas.drawPath(_cone, _paint..color = color.withValues(alpha: 0.28));
  }

  void _drawHunter(Canvas canvas, Hunter hunter) => canvas
    ..save()
    ..translate(hunter.position.x, hunter.position.y)
    ..rotate(hunter.facing)
    ..drawPath(_arrow, _outline..color = GamePalette.ink)
    ..drawPath(_arrow, _paint..color = _colorOf(hunter))
    ..restore();

  /// Hollow, and gone after a while.
  void _drawWhereHeWas(Canvas canvas, Hunter hunter, double now) {
    final seen = _lastKnown[hunter];
    if (seen == null) return;
    final left = 1 - (now - seen.at) / _secondsRemembered;
    canvas
      ..save()
      ..translate(seen.x, seen.y)
      ..rotate(seen.facing)
      ..drawPath(
        _arrow,
        _outline..color = _colorOf(hunter).withValues(alpha: left),
      )
      ..restore();
  }

  /// A teacher means detention and a boy from St Aldric's a beating.
  static Color _colorOf(Hunter hunter) =>
      hunter.profile.isStaff ? GamePalette.staff : GamePalette.alarm;

  void _drawPlayer(Canvas canvas, Player player) {
    canvas
      ..save()
      ..translate(player.position.x, player.position.y)
      ..rotate(player.angle)
      ..drawPath(_arrow, _outline..color = GamePalette.ink)
      ..drawPath(_arrow, _paint..color = const Color(0xFFFFFFFF))
      ..restore();
  }
}

typedef _Sighting = ({double x, double y, double facing, double at});
typedef _Ripple = ({double x, double y, double reach, double since});
