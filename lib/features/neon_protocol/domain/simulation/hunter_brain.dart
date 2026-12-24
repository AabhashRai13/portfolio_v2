import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/cover.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

typedef Noise = ({Vector2 position, double loudness});

/// Moves the hunters around the school and decides what they notice.
class HunterBrain {
  HunterBrain(this._grid, this._random, this._haze, this._cover);

  static const double _touchRange = 0.6;

  /// Suspicion at which a hunter comes over to look.
  static const double curiosity = 0.4;
  static const double _secondsToRecogniseNearby = 0.7;
  static const double _extraSecondsPerCell = 0.2;
  static const double _calmPerSecond = 0.2;
  static const double _turnPerSecond = 3.5;
  static const double _shortestRest = 1.2;
  static const double _longestRest = 3;
  static const double _lookAroundSeconds = 4;
  static const double stunSeconds = 4;
  static const double _arrivalDistance = 0.3;

  final LevelGrid _grid;
  final math.Random _random;
  final Haze _haze;
  final Cover _cover;

  /// Whether he sees the player and has made up his mind to come over.
  static bool hasSpottedPlayer(Hunter hunter) =>
      hunter.seesPlayer && hunter.suspicion >= curiosity;

  void update(
    Hunter hunter, {
    required Player player,
    required List<Hunter> others,
    required List<Noise> noises,
    required double dt,
  }) {
    hunter.stateTime += dt;
    if (hunter.isStunned) return _comeRound(hunter);
    _look(hunter, player, dt);
    if (_touches(hunter, player)) setOn(hunter, player);
    if (!hunter.seesPlayer) _listen(hunter, noises);
    _act(hunter, player, dt);
    _keepClearOf(others, hunter);
  }

  void noticeHiding(Hunter hunter, Player player) {
    hunter.sawPlayerHide = hasSpottedPlayer(hunter);
    if (hunter.sawPlayerHide) _search(hunter, player.hidingEntrance!);
  }

  /// Being sure of the player is not enough: he has to get hold of him.
  bool catches(Hunter hunter, Player player) {
    if (hunter.isStunned) return false;
    if (player.hidingEntrance case final entrance?) {
      return hunter.sawPlayerHide && _hasReached(hunter, entrance);
    }
    return _touches(hunter, player);
  }

  /// Leaves him in no doubt of the player, whom he goes straight for.
  void setOn(Hunter hunter, Player player) {
    hunter
      ..seesPlayer = true
      ..suspicion = 1;
    _chase(hunter, player.position);
  }

  bool _touches(Hunter hunter, Player player) =>
      !player.isHiding &&
      hunter.position.distanceTo(player.position) < _touchRange &&
      hasLineOfSight(_grid, hunter.position, player.position);

  /// Has him forget the player and go about his day again.
  void sendBack(Hunter hunter) {
    hunter
      ..suspicion = 0
      ..seesPlayer = false
      ..sawPlayerHide = false
      ..hasCalledTheOthers = false
      ..windUp = null;
    if (!hunter.isStunned) _rest(hunter);
  }

  /// Knocks everything he knew out of his head for a while.
  void stun(Hunter hunter) => hunter
    ..suspicion = 0
    ..seesPlayer = false
    ..sawPlayerHide = false
    ..enter(HunterState.stunned);

  void _comeRound(Hunter hunter) {
    if (hunter.stateTime < stunSeconds) return;
    hunter.enter(HunterState.lookingAround);
  }

  void _look(Hunter hunter, Player player, double dt) {
    final toPlayer = player.position - hunter.position;
    hunter.seesPlayer = !player.isHiding && _canSee(hunter, player, toPlayer);
    if (!hunter.seesPlayer) {
      hunter.suspicion = math.max(0, hunter.suspicion - _calmPerSecond * dt);
      return;
    }
    final seconds =
        _secondsToRecogniseNearby + toPlayer.length * _extraSecondsPerCell;
    hunter.suspicion = math.min(
      1,
      hunter.suspicion +
          dt *
              hunter.profile.watchfulness *
              player.pace.visibility *
              _cover.visibilityShare(player) /
              seconds,
    );
    if (hunter.suspicion >= 1) return _chase(hunter, player.position);
    if (hunter.suspicion >= curiosity) _search(hunter, player.position);
  }

  bool _canSee(Hunter hunter, Player player, Vector2 toPlayer) {
    final distance = toPlayer.length;
    if (distance > _sightRangeOf(hunter)) return false;
    final ahead = Vector2(math.cos(hunter.facing), math.sin(hunter.facing));
    final cosHalfSightCone = math.cos(hunter.profile.sightHalfAngle);
    return ahead.dot(toPlayer) >= distance * cosHalfSightCone &&
        hasLineOfSight(_grid, hunter.position, player.position) &&
        !_haze.hides(hunter.position, player.position) &&
        !_cover.hides(player, hunter.position);
  }

  double _sightRangeOf(Hunter hunter) =>
      hunter.profile.sightRange *
      _haze.sightShare(
        underRoof: _grid.isRoofed(
          hunter.position.x.floor(),
          hunter.position.y.floor(),
        ),
      );

  void _listen(Hunter hunter, List<Noise> noises) {
    final latest = noises.where((noise) => _reaches(noise, hunter)).lastOrNull;
    if (latest != null) _search(hunter, latest.position);
  }

  static bool _reaches(Noise noise, Hunter hunter) =>
      hunter.position.distanceTo(noise.position) <=
      noise.loudness * hunter.profile.hearing;

  /// A hunter who is already running after the player keeps running.
  void _search(Hunter hunter, Vector2 position) {
    _headFor(hunter, position);
    if (hunter.state == HunterState.searching || hunter.isChasing) return;
    hunter.enter(HunterState.searching);
  }

  void _chase(Hunter hunter, Vector2 position) {
    _headFor(hunter, position);
    if (!hunter.isChasing) hunter.enter(HunterState.chasing);
  }

  void _headFor(Hunter hunter, Vector2 position) {
    final (x, y) = (position.x.floor(), position.y.floor());
    if (!hunter.route.leadsTo(x, y)) hunter.route.rebuild(x, y);
  }

  void _act(Hunter hunter, Player player, double dt) {
    switch (hunter.state) {
      case HunterState.waiting:
        _sway(hunter, dt);
        if (hunter.stateTime >= hunter.restSeconds) _startPatrol(hunter);
      case HunterState.patrolling:
        _follow(hunter, hunter.profile.strollSpeed, dt);
        if (_hasReachedGoal(hunter)) _rest(hunter);
      case HunterState.searching when hunter.seesPlayer:
        _facePlayer(hunter, player, dt);
        _follow(hunter, hunter.profile.strollSpeed, dt, turns: false);
      case HunterState.searching:
        _follow(hunter, hunter.profile.searchSpeed, dt);
        if (_hasReachedGoal(hunter)) hunter.enter(HunterState.lookingAround);
      case HunterState.chasing when hunter.isTakingAim:
        _facePlayer(hunter, player, dt);
      case HunterState.chasing when hunter.seesPlayer:
        _runAt(hunter, player, dt);
      case HunterState.chasing:
        _follow(hunter, hunter.profile.chaseSpeed, dt);
        if (_hasReachedGoal(hunter)) hunter.enter(HunterState.lookingAround);
      case HunterState.stunned:
        break;
      case HunterState.lookingAround:
        hunter.sawPlayerHide = false;
        hunter.facing += math.sin(hunter.stateTime * 1.6) * 1.9 * dt;
        if (hunter.stateTime >= _lookAroundSeconds) _startPatrol(hunter);
    }
  }

  void _sway(Hunter hunter, double dt) =>
      hunter.facing += math.cos(hunter.stateTime * 1.4) * 0.9 * dt;

  void _rest(Hunter hunter) => hunter
    ..restSeconds =
        _shortestRest + _random.nextDouble() * (_longestRest - _shortestRest)
    ..enter(HunterState.waiting);

  void _startPatrol(Hunter hunter) {
    if (hunter.beat.isEmpty) return _rest(hunter);
    final (x, y) = hunter.beat[_random.nextInt(hunter.beat.length)];
    hunter
      ..route.rebuild(x, y)
      ..enter(HunterState.patrolling);
  }

  void _facePlayer(Hunter hunter, Player player, double dt) {
    final toPlayer = player.position - hunter.position;
    hunter.turnTowards(
      math.atan2(toPlayer.y, toPlayer.x),
      atMost: _turnPerSecond * dt,
    );
  }

  /// Straight at the player, whom he can see, instead of from cell to cell.
  void _runAt(Hunter hunter, Player player, double dt) {
    final toPlayer = player.position - hunter.position;
    if (toPlayer.length2 == 0) return;
    _facePlayer(hunter, player, dt);
    _walk(hunter, toPlayer.normalized(), hunter.profile.chaseSpeed, dt);
  }

  void _follow(Hunter hunter, double speed, double dt, {bool turns = true}) {
    final direction = hunter.route.directionFrom(hunter.position);
    if (direction == null || _hasReachedGoal(hunter)) return;
    if (turns) {
      hunter.turnTowards(
        math.atan2(direction.y, direction.x),
        atMost: _turnPerSecond * dt,
      );
    }
    _walk(hunter, direction, speed, dt);
  }

  void _walk(Hunter hunter, Vector2 direction, double speed, double dt) {
    _openDoorAhead(hunter, direction);
    final start = hunter.position;
    _move(hunter, direction * (speed * dt));
    hunter.walked += hunter.position.distanceTo(start);
  }

  void _openDoorAhead(Hunter hunter, Vector2 direction) {
    final ahead = hunter.position + direction * 0.7;
    final door = _grid.doorAt(ahead.x.floor(), ahead.y.floor());
    if (door != null && !door.isOpening) door.open();
  }

  bool _hasReachedGoal(Hunter hunter) {
    final cellsLeft = hunter.route.distanceAt(
      hunter.position.x.floor(),
      hunter.position.y.floor(),
    );
    return cellsLeft < 0 ||
        cellsLeft == 0 && _hasReached(hunter, hunter.position);
  }

  /// Whether he stands in the middle of the cell that [place] is in.
  bool _hasReached(Hunter hunter, Vector2 place) {
    final centre = Vector2(place.x.floor() + 0.5, place.y.floor() + 0.5);
    return hunter.position.distanceTo(centre) < _arrivalDistance;
  }

  void _keepClearOf(List<Hunter> others, Hunter hunter) {
    for (final other in others) {
      if (identical(other, hunter)) continue;
      final away = hunter.position - other.position;
      final overlap = Hunter.radius * 2 - away.length;
      if (overlap <= 0) continue;
      final direction = away.length2 == 0 ? Vector2(1, 0) : away.normalized();
      _move(hunter, direction * (overlap / 2));
    }
  }

  void _move(Hunter hunter, Vector2 delta) => hunter.position = moveCircle(
    _grid,
    hunter.position,
    delta,
    radius: Hunter.radius,
  );
}
