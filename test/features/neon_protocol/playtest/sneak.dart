import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// Plays as somebody does who reads the map: he knows only of the hunters
/// that it shows, keeps out of what they see, goes quietly near them, waits
/// for his chance and throws a ball when he has waited long enough.
class Sneak {
  Sneak(this.world, {this.throwsBalls = true});

  static const double frame = 1 / 60;
  static const double _inHisEyes = 60;
  static const double _besideHim = 25;
  static const double _keepsQuietWithin = 3.6;
  static const double _secondsOfPatience = 4;
  static const double _secondsBetweenThoughts = 0.2;

  final GameWorld world;
  final bool throwsBalls;
  final PlayerIntent intent = PlayerIntent();
  final List<GameEvent> events = [];

  double _sinceThought = double.infinity;
  double _waited = 0;
  Vector2? _next;

  /// Plays until he is within reach of [goal], or [seconds] have gone by, or
  /// [until] says so.
  bool goTo(Cell goal, {double seconds = 120, bool Function()? until}) {
    final end = world.elapsed + seconds;
    while (world.status == WorldStatus.running && world.elapsed < end) {
      if (until?.call() ?? false) return false;
      if (_centreOf(goal).distanceTo(world.player.position) < 0.45) return true;
      _playOneFrame(goal);
    }
    return world.status == WorldStatus.escaped;
  }

  void _playOneFrame(Cell goal) {
    _sinceThought += frame;
    if (_sinceThought >= _secondsBetweenThoughts) {
      _sinceThought = 0;
      _think(goal);
    }
    final next = _next;
    final toNext = next == null ? null : next - world.player.position;
    final isMoving = toNext != null && toNext.length > 0.08;
    intent.forward = isMoving ? 1 : 0;
    if (isMoving) {
      world.player.angle = math.atan2(toNext.y, toNext.x);
      _openDoorAhead();
      _waited = 0;
    } else {
      _waited += frame;
    }
    intent
      ..creep = _nearestKnown() < _keepsQuietWithin
      ..run = world.awareness == Awareness.chased;
    step();
  }

  void standFor({required num seconds, bool Function()? until}) {
    intent.forward = 0;
    final end = world.elapsed + seconds;
    while (world.status == WorldStatus.running && world.elapsed < end) {
      if (until?.call() ?? false) return;
      step();
    }
  }

  /// As far as a level throw carries.
  void throwTowards(double angle) {
    if (world.player.balls == 0) return;
    intent.forward = 0;
    world.player.angle = angle;
    step();
    intent.throwBall = true;
    step();
  }

  /// Takes a step without a look round him.
  void walkTowards(Vector2 place) {
    final way = place - world.player.position;
    intent
      ..forward = 1
      ..creep = false
      ..run = false;
    world.player.angle = math.atan2(way.y, way.x);
    _openDoorAhead();
    step();
  }

  void step() {
    world.step(frame, intent);
    events.addAll(world.takeEvents());
  }

  void _openDoorAhead() {
    final player = world.player;
    final ahead =
        player.position +
        Vector2(math.cos(player.angle), math.sin(player.angle)) * 0.8;
    final door = world.grid.doorAt(ahead.x.floor(), ahead.y.floor());
    if (door != null && !door.isOpening) intent.interact = true;
  }

  Iterable<Hunter> get _known => world.hunters.where(
    (hunter) => world.isAwareOf(hunter) && !hunter.isHelpless,
  );

  double _nearestKnown() => _known.fold(
    double.infinity,
    (nearest, hunter) => math.min(
      nearest,
      hunter.position.distanceTo(world.player.position),
    ),
  );

  void _think(Cell goal) {
    final here = _cellOf(world.player.position);
    final way = _cheapestWay(here, goal);
    final next = way.length < 2 ? goal : way[1];
    final risk = _riskAt(next);
    if (risk < _besideHim || risk < _riskAt(here)) {
      _next = _centreOf(next);
      return;
    }
    if (throwsBalls && _waited > _secondsOfPatience && _throwAway(way)) return;
    _next = _centreOf(_safestNear(here));
  }

  double _riskAt(Cell cell) {
    var risk = 0.0;
    final place = _centreOf(cell);
    for (final hunter in _known) {
      final toPlace = place - hunter.position;
      final gap = toPlace.length;
      if (gap > hunter.profile.sightRange + 0.5) continue;
      if (!hasLineOfSight(world.grid, hunter.position, place)) continue;
      final turn = (math.atan2(toPlace.y, toPlace.x) - hunter.facing).abs();
      final aside = math.min(
        turn % (2 * math.pi),
        2 * math.pi - turn % (2 * math.pi),
      );
      if (gap < 1.3) {
        risk += _inHisEyes * 2;
      } else if (aside < hunter.profile.sightHalfAngle + 0.15) {
        risk += _inHisEyes * (1.2 - gap / (hunter.profile.sightRange + 1));
      } else if (gap < 2.2) {
        risk += _besideHim;
      } else {
        risk += 3;
      }
    }
    return risk;
  }

  List<Cell> _cheapestWay(Cell from, Cell to) {
    final grid = world.grid;
    final cost = <Cell, double>{from: 0};
    final cameFrom = <Cell, Cell>{};
    final open = {from};
    final done = <Cell>{};
    while (open.isNotEmpty) {
      final cell = open.reduce((a, b) => cost[a]! <= cost[b]! ? a : b);
      if (cell == to) break;
      open.remove(cell);
      done.add(cell);
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final beside = (x: cell.x + dx, y: cell.y + dy);
        final isShut =
            grid.blocks(beside.x, beside.y) &&
            grid.doorAt(beside.x, beside.y) == null;
        if (isShut || done.contains(beside)) continue;
        final price = cost[cell]! + 1 + _riskAt(beside) / 4;
        if (price >= (cost[beside] ?? double.infinity)) continue;
        cost[beside] = price;
        cameFrom[beside] = cell;
        open.add(beside);
      }
    }
    if (!cameFrom.containsKey(to)) return [from];
    final way = [to];
    while (way.last != from) {
      way.add(cameFrom[way.last]!);
    }
    return way.reversed.toList();
  }

  Cell _safestNear(Cell here) {
    var best = here;
    var least = _riskAt(here);
    for (var y = here.y - 3; y <= here.y + 3; y++) {
      for (var x = here.x - 3; x <= here.x + 3; x++) {
        if (world.grid.blocks(x, y)) continue;
        final cell = (x: x, y: y);
        final walk = (x - here.x).abs() + (y - here.y).abs();
        final risk = _riskAt(cell) + walk * 0.5;
        if (risk >= least) continue;
        best = cell;
        least = risk;
      }
    }
    if (best == here) return here;
    final way = _cheapestWay(here, best);
    return way.length > 1 ? way[1] : here;
  }

  /// Aims all round him for the place that draws them furthest from his way.
  bool _throwAway(List<Cell> way) {
    final player = world.player;
    if (player.balls == 0) return false;
    final before = (player.angle, player.pitch);
    double? best;
    var bestAim = before;
    intent
      ..forward = 0
      ..aim = true;
    for (var turn = 0; turn < 12; turn++) {
      for (final pitch in const [-0.3, 0.0, 0.25]) {
        player
          ..angle = turn * math.pi / 6
          ..pitch = pitch;
        step();
        final aimed = world.aimedThrow;
        if (aimed == null || aimed.hits != null || aimed.heardBy.isEmpty) {
          continue;
        }
        final fromHim = aimed.landing.distanceTo(player.position);
        if (fromHim < 3) continue;
        final fromWay = way
            .take(10)
            .map((cell) => _centreOf(cell).distanceTo(aimed.landing))
            .reduce(math.min);
        final worth = fromWay + fromHim * 0.3;
        if (worth <= (best ?? 0)) continue;
        best = worth;
        bestAim = (player.angle, player.pitch);
      }
    }
    intent.aim = false;
    final (angle, pitch) = best == null ? before : bestAim;
    player
      ..angle = angle
      ..pitch = pitch;
    if (best == null) return false;
    step();
    intent.throwBall = true;
    step();
    player.pitch = 0;
    _waited = 0;
    return true;
  }

  static Cell _cellOf(Vector2 place) =>
      (x: place.x.floor(), y: place.y.floor());
  static Vector2 _centreOf(Cell cell) => Vector2(cell.x + 0.5, cell.y + 0.5);
}
