import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/cover.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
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
  static const double reelSeconds = 1.5;

  /// How far from the player a shove leaves him, where there is room.
  static const double _shovedOutTo = 1.6;
  static const double _arrivalDistance = 0.3;

  /// From the middle of a desk to somebody who stands right beside it.
  static const double _besideFurniture = 0.8;
  static const double _reachUnderFurniture = 1.25;

  /// How near somebody who is looking for the player bends down to see under
  /// things, and how plainly he then sees him.
  static const double _bendsDownFrom = 1.8;
  static const double _visibilityUnderFurniture = 1.6;
  static const double _visibilityOfAHead = 0.4;

  static const int _furthestPlaceToCheck = 5;
  static const double listenSeconds = 3;
  static const double _breathThatGivesAway = 0.6;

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
    if (hunter.isReeling) return _findHisFeet(hunter, dt);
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
    if (hunter.isHelpless) return false;
    if (player.hidingEntrance case final entrance?) {
      return hunter.sawPlayerHide &&
          (_hasReached(hunter, entrance) || _isListeningAt(hunter, player));
    }
    if (player.isTuckedUnder) {
      return hunter.isChasing &&
          hunter.seesPlayer &&
          _reachesUnderTo(hunter, player);
    }
    return _touches(hunter, player);
  }

  /// The far corner of a desk is further off than his arm is long, but he
  /// gets no nearer to it than right beside the desk.
  bool _reachesUnderTo(Hunter hunter, Player player) =>
      hunter.position.distanceTo(player.position) < _reachUnderFurniture ||
      _hasReached(hunter, player.position);

  static bool _isListeningAt(Hunter hunter, Player player) =>
      hunter.state == HunterState.listening &&
      hunter.placeToCheck ==
          (x: player.position.x.floor(), y: player.position.y.floor());

  /// Leaves him in no doubt of the player, whom he goes straight for.
  void setOn(Hunter hunter, Player player) {
    hunter
      ..seesPlayer = true
      ..suspicion = 1;
    _chase(hunter, player.position);
  }

  bool _touches(Hunter hunter, Player player) =>
      !player.isHiding &&
      !player.isTuckedUnder &&
      hunter.position.distanceTo(player.position) < _touchRange &&
      hasLineOfSight(_grid, hunter.position, player.position);

  /// Has him forget the player and go about his day again.
  void sendBack(Hunter hunter) {
    hunter
      ..suspicion = 0
      ..seesPlayer = false
      ..sawPlayerHide = false
      ..hasCalledTheOthers = false
      ..hasMadeOutPlayer = false
      ..isOffRound = true
      ..windUp = null
      ..reelingLeft = 0;
    if (!hunter.isStunned) _rest(hunter);
  }

  /// Knocks everything he knew out of his head for a while.
  void stun(Hunter hunter) => hunter
    ..suspicion = 0
    ..seesPlayer = false
    ..sawPlayerHide = false
    ..hasMadeOutPlayer = false
    ..reelingLeft = 0
    ..enter(HunterState.stunned);

  /// Sends him staggering back from the player, and leaves him in no doubt
  /// of who did it.
  void shoveBack(Hunter hunter, Player player) {
    setOn(hunter, player);
    final away = hunter.position - player.position;
    final direction = away.length2 == 0
        ? Vector2(math.cos(player.angle), math.sin(player.angle))
        : away.normalized();
    _move(hunter, direction * math.max(0, _shovedOutTo - away.length));
    hunter
      ..windUp = null
      ..reelingLeft = reelSeconds;
  }

  void _findHisFeet(Hunter hunter, double dt) =>
      hunter.reelingLeft = math.max(0, hunter.reelingLeft - dt);

  void _comeRound(Hunter hunter) {
    if (hunter.stateTime < stunSeconds) return;
    hunter.enter(HunterState.lookingAround);
  }

  void _look(Hunter hunter, Player player, double dt) {
    final toPlayer = player.position - hunter.position;
    final visibility = _visibilityTo(hunter, player, toPlayer);
    hunter.seesPlayer = visibility > 0;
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
              visibility /
              seconds,
    );
    if (hunter.suspicion >= 1) return _chase(hunter, player.position);
    if (hunter.suspicion >= curiosity) _search(hunter, player.position);
  }

  /// How plainly he sees the player, where 1 is standing in the open and 0 is
  /// not at all.
  double _visibilityTo(Hunter hunter, Player player, Vector2 toPlayer) {
    if (player.isHiding || !_looksTowards(hunter, toPlayer)) return 0;
    if (_haze.hides(hunter.position, player.position)) return 0;
    if (player.isTuckedUnder) {
      return _bendsDownTo(hunter, player) ? _visibilityUnderFurniture : 0;
    }
    if (_seesPart(hunter, player, player.position)) {
      return _cover.visibilityShare(player);
    }
    final head = player.headRoundCorner;
    final isHeadSeen = head != null && _seesPart(hunter, player, head);
    return isHeadSeen ? _visibilityOfAHead : 0;
  }

  bool _looksTowards(Hunter hunter, Vector2 toPlayer) {
    final distance = toPlayer.length;
    if (distance > _sightRangeOf(hunter)) return false;
    final ahead = Vector2(math.cos(hunter.facing), math.sin(hunter.facing));
    final cosHalfSightCone = math.cos(hunter.profile.sightHalfAngle);
    return ahead.dot(toPlayer) >= distance * cosHalfSightCone;
  }

  bool _seesPart(Hunter hunter, Player player, Vector2 part) =>
      hasLineOfSight(_grid, hunter.position, part) &&
      !_cover.hides(player, hunter.position, at: part);

  bool _bendsDownTo(Hunter hunter, Player player) =>
      hunter.isAlert &&
      hunter.position.distanceTo(player.position) < _bendsDownFrom &&
      hasLineOfSightInto(_grid, hunter.position, player.position);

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
        if (hunter.stateTime >= _lookAroundSeconds) _leaveOff(hunter);
      case HunterState.checking:
        _follow(hunter, hunter.profile.strollSpeed, dt);
        if (_hasReachedGoal(hunter)) _startListening(hunter);
      case HunterState.listening:
        _listenAtTheDoor(hunter, player, dt);
    }
  }

  /// One who knows that the player is about looks into the nearest hiding
  /// place before he goes back to his day.
  void _leaveOff(Hunter hunter) {
    final place = hunter.hasMadeOutPlayer ? _nearestHidingPlace(hunter) : null;
    if (place == null) return _startPatrol(hunter);
    hunter
      ..placeToCheck = place
      ..route.rebuild(place.x, place.y)
      ..enter(HunterState.checking);
  }

  Cell? _nearestHidingPlace(Hunter hunter) {
    final (x, y) = (hunter.position.x.floor(), hunter.position.y.floor());
    final walk = FlowField(_grid)..rebuild(x, y);
    Cell? nearest;
    var fewestSteps = _furthestPlaceToCheck + 1;
    for (var placeY = y - fewestSteps; placeY <= y + fewestSteps; placeY++) {
      for (var placeX = x - fewestSteps; placeX <= x + fewestSteps; placeX++) {
        if (!_grid.tileAt(placeX, placeY).isHidingPlace) continue;
        final steps = _stepsToTheDoorOf(placeX, placeY, walk);
        if (steps == null || steps >= fewestSteps) continue;
        nearest = (x: placeX, y: placeY);
        fewestSteps = steps;
      }
    }
    return nearest;
  }

  static int? _stepsToTheDoorOf(int x, int y, FlowField walk) {
    int? fewest;
    for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final steps = walk.distanceAt(x + dx, y + dy);
      if (steps < 0 || steps >= (fewest ?? steps + 1)) continue;
      fewest = steps;
    }
    return fewest;
  }

  void _startListening(Hunter hunter) => hunter
    ..breathHeard = 0
    ..enter(HunterState.listening);

  /// Finds the player by his breath, unless he holds it for long enough.
  void _listenAtTheDoor(Hunter hunter, Player player, double dt) {
    final place = hunter.placeToCheck!;
    final toPlace = _centreOf(place) - hunter.position;
    hunter.turnTowards(
      math.atan2(toPlace.y, toPlace.x),
      atMost: _turnPerSecond * dt,
    );
    final hearsHim =
        player.isHiding &&
        !player.isHoldingBreath &&
        _isListeningAt(hunter, player);
    if (hearsHim) hunter.breathHeard += dt;
    if (hunter.breathHeard >= _breathThatGivesAway) {
      hunter.sawPlayerHide = true;
    } else if (hunter.stateTime >= listenSeconds) {
      _startPatrol(hunter);
    }
  }

  void _sway(Hunter hunter, double dt) =>
      hunter.facing += math.cos(hunter.stateTime * 1.4) * 0.9 * dt;

  void _rest(Hunter hunter) => hunter
    ..restSeconds =
        _shortestRest + _random.nextDouble() * (_longestRest - _shortestRest)
    ..enter(HunterState.waiting);

  void _startPatrol(Hunter hunter) {
    final goal = hunter.round.isEmpty
        ? _anyOfHisBeat(hunter)
        : _takeNextStop(hunter);
    if (goal == null) return _rest(hunter);
    hunter
      ..route.rebuild(goal.x, goal.y)
      ..enter(HunterState.patrolling);
  }

  Cell? _anyOfHisBeat(Hunter hunter) {
    if (hunter.beat.isEmpty) return null;
    final (x, y) = hunter.beat[_random.nextInt(hunter.beat.length)];
    return (x: x, y: y);
  }

  Cell _takeNextStop(Hunter hunter) {
    if (hunter.isOffRound) _rejoinRound(hunter);
    final stop = hunter.round[hunter.nextStop];
    hunter.nextStop = (hunter.nextStop + 1) % hunter.round.length;
    return stop;
  }

  void _rejoinRound(Hunter hunter) {
    double distanceTo(Cell stop) =>
        hunter.position.distanceToSquared(_centreOf(stop));
    final nearest = hunter.round.reduce(
      (best, stop) => distanceTo(stop) < distanceTo(best) ? stop : best,
    );
    hunter
      ..nextStop = hunter.round.indexOf(nearest)
      ..isOffRound = false;
  }

  static Vector2 _centreOf(Cell cell) => Vector2(cell.x + 0.5, cell.y + 0.5);

  void _facePlayer(Hunter hunter, Player player, double dt) {
    final toPlayer = player.position - hunter.position;
    hunter.turnTowards(
      math.atan2(toPlayer.y, toPlayer.x),
      atMost: _turnPerSecond * dt,
    );
  }

  /// Straight at the player, whom he can see, or round whatever he sees him
  /// over.
  void _runAt(Hunter hunter, Player player, double dt) {
    final toPlayer = player.position - hunter.position;
    if (toPlayer.length2 == 0) return;
    final hasFurnitureInTheWay =
        endOfLastLowTile(_grid, hunter.position, player.position) != null;
    if (hasFurnitureInTheWay || player.isTuckedUnder) {
      return _follow(hunter, hunter.profile.chaseSpeed, dt);
    }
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
    if (hunter.route.endsAtAnObstacle && cellsLeft == 1) {
      return _hasReached(hunter, hunter.route.goal);
    }
    return cellsLeft < 0 ||
        cellsLeft == 0 && _hasReached(hunter, hunter.position);
  }

  /// Whether he stands in the middle of the cell that [place] is in, or right
  /// beside it where he cannot get in.
  bool _hasReached(Hunter hunter, Vector2 place) {
    final cell = (x: place.x.floor(), y: place.y.floor());
    final nearEnough = _grid.blocks(cell.x, cell.y)
        ? _besideFurniture
        : _arrivalDistance;
    return hunter.position.distanceTo(_centreOf(cell)) < nearEnough;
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
