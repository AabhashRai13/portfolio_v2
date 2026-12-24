import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_population.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

export 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart'
    show Interaction;

enum WorldStatus { running, caught, escaped }

/// How much the hunters know of the player.
enum Awareness { unnoticed, suspicious, spotted }

class GameWorld {
  GameWorld(this.level, {math.Random? random})
    : grid = LevelGrid.parse(
        level.rows,
        isIndoors: !level.theme.isOutdoors,
      ),
      _random = random ?? math.Random() {
    final population = LevelPopulation(grid);
    player = population.player;
    hunters = population.hunters;
    pickups = population.pickups;
    remainingErrands = [...level.errands];
  }

  static const double _longestStep = 0.05;
  static const double _pickupReach = 0.6;
  static const double _doorLoudness = 4;
  static const double _ballLoudness = 8;
  static const double _callLoudness = 16;
  static const double _hearingRange = 7;
  static const double _secondsOnAir = 8;

  final LevelDefinition level;
  final LevelGrid grid;
  late final Player player;
  late final List<Hunter> hunters;
  late final List<Pickup> pickups;
  late final List<Errand> remainingErrands;
  final List<ThrownBall> balls = [];
  double elapsed = 0;
  WorldStatus status = WorldStatus.running;

  /// Whoever ended it, once the player is caught.
  HunterProfile? caughtBy;

  final math.Random _random;
  late final Fixtures _fixtures = Fixtures(grid);
  late final HunterBrain _brain = HunterBrain(grid, _random);
  final List<Noise> _noises = [];

  /// Made while the hunters were listening, so heard on the next step.
  final List<Noise> _calls = [];
  List<GameEvent> _events = [];
  Message? _lastMessage;
  double _messageEnds = 0;

  bool get isExitOpen => remainingErrands.isEmpty;

  String get objective => isExitOpen
      ? 'Get to the ${level.exit}'
      : remainingErrands.first.objective;

  /// The objective in as few words as the level has for it.
  String get objectiveTitle =>
      isExitOpen ? objective : remainingErrands.first.title ?? objective;

  /// The name of the part of the level that the player is in, if it has one.
  String? get location =>
      level.areaAt(player.position.x.floor(), player.position.y.floor())?.name;

  Message? get message => elapsed < _messageEnds ? _lastMessage : null;

  Interaction? get availableInteraction => _fixtures.availableTo(player);

  /// How close the player is to being recognised, from 0 to 1.
  double get danger =>
      hunters.fold(0, (most, hunter) => math.max(most, hunter.suspicion));

  Awareness get awareness {
    if (hunters.any(HunterBrain.hasSpottedPlayer)) return Awareness.spotted;
    final isSuspected = hunters.any(
      (hunter) => hunter.suspicion > 0 || hunter.isAlert,
    );
    return isSuspected ? Awareness.suspicious : Awareness.unnoticed;
  }

  /// Whether the player can see this hunter or hear his footsteps.
  bool isAwareOf(Hunter hunter) {
    final distance = hunter.position.distanceTo(player.position);
    if (distance <= _hearingRange) return true;
    final isInView =
        player.bearingOf(hunter.position - player.position).abs() < 1;
    return isInView && hasLineOfSight(grid, player.position, hunter.position);
  }

  List<GameEvent> takeEvents() {
    if (_events.isEmpty) return const [];
    final events = _events;
    _events = [];
    return events;
  }

  void step(double dt, PlayerIntent intent) {
    if (status != WorldStatus.running) return;
    final time = math.min(dt, _longestStep);
    elapsed += time;
    _noises
      ..clear()
      ..addAll(_calls);
    _calls.clear();
    _movePlayer(intent, time);
    if (intent.throwBall) _throwBall();
    if (intent.interact) _interact();
    _updateBalls(time);
    _updateDoors(time);
    _updateHunters(time);
    _collectPickups();
    _endIfDecided();
    intent.clearOneShots();
  }

  void _movePlayer(PlayerIntent intent, double dt) {
    player.move(intent, grid, dt);
    _makeNoise(player.position, player.loudness);
  }

  void _throwBall() {
    if (player.balls == 0 || player.isHiding) return;
    player
      ..balls -= 1
      ..faceAhead();
    balls.add(ThrownBall.from(player));
    _emit(GameEventType.ballThrown, player.position);
  }

  void _interact() {
    switch (_fixtures.operate(player)) {
      case Interaction.hide:
        for (final hunter in hunters) {
          _brain.noticeHiding(hunter, player);
        }
        _emit(GameEventType.hidden, player.position);
      case Interaction.leaveHiding:
        for (final hunter in hunters) {
          hunter.sawPlayerHide = false;
        }
        _emit(GameEventType.leftHiding, player.position);
      case Interaction.openDoor:
        if (player.pace != Pace.creep) {
          _makeNoise(_fixtures.facedCentre, _doorLoudness);
        }
      case null:
        break;
    }
  }

  void _updateBalls(double dt) {
    for (final ball in balls) {
      if (!ball.update(dt, grid)) continue;
      _makeNoise(ball.position, _ballLoudness);
      _emit(GameEventType.ballBounced, ball.position);
    }
    balls.removeWhere((ball) {
      if (!ball.isAtRest) return false;
      pickups.add(Pickup(type: PickupType.ball, position: ball.position));
      return true;
    });
  }

  void _updateDoors(double dt) {
    for (final position in _fixtures.updateDoors(dt, player, hunters)) {
      _emit(GameEventType.doorOpened, position);
    }
  }

  /// Only the nearest hunter's steps are heard, so that they tell the player
  /// where the closest danger is.
  void _updateHunters(double dt) {
    final nearest = _nearestHunter();
    for (final hunter in hunters) {
      final wasAlert = hunter.isAlert;
      final steps = hunter.walked ~/ Hunter.stride;
      _brain.update(
        hunter,
        player: player,
        others: hunters,
        noises: _noises,
        dt: dt,
      );
      final hasStepped = hunter.walked ~/ Hunter.stride > steps;
      if (hasStepped && identical(hunter, nearest)) {
        _emit(GameEventType.footstep, hunter.position);
      }
      if (hunter.isAlert && !wasAlert) {
        _emit(GameEventType.suspicionRaised, hunter.position);
      }
      if (hunter.profile.callsTheOthers) _callOnFirstSight(hunter);
    }
  }

  Hunter? _nearestHunter() {
    Hunter? nearest;
    for (final hunter in hunters) {
      if (nearest == null || _distanceTo(hunter) < _distanceTo(nearest)) {
        nearest = hunter;
      }
    }
    return nearest;
  }

  double _distanceTo(Hunter hunter) =>
      hunter.position.distanceToSquared(player.position);

  /// Once for each search, however often he loses sight of the player.
  void _callOnFirstSight(Hunter hunter) {
    if (!hunter.isAlert) hunter.hasCalledTheOthers = false;
    if (hunter.hasCalledTheOthers) return;
    if (!HunterBrain.hasSpottedPlayer(hunter)) return;
    hunter.hasCalledTheOthers = true;
    _calls.add((position: player.position.clone(), loudness: _callLoudness));
    _emit(
      hunter.profile.isStaff
          ? GameEventType.whistleBlown
          : GameEventType.shouted,
      hunter.position,
    );
  }

  void _collectPickups() {
    if (player.isHiding) return;
    for (final pickup in pickups) {
      if (pickup.collected) continue;
      if (pickup.position.distanceTo(player.position) > _pickupReach) continue;
      pickup.type == PickupType.ball ? _takeBall(pickup) : _takeItem(pickup);
    }
  }

  void _takeBall(Pickup ball) {
    if (player.balls == Player.mostBalls) return;
    ball.collected = true;
    player.balls++;
    _emit(GameEventType.ballTaken, ball.position);
  }

  void _takeItem(Pickup item) {
    item.collected = true;
    _emit(GameEventType.itemTaken, item.position);
    final errand = remainingErrands.indexWhere((e) => e.item == item.type);
    if (errand < 0) return;
    _lastMessage = remainingErrands.removeAt(errand).reply;
    _messageEnds = elapsed + _secondsOnAir;
    if (isExitOpen) _emit(GameEventType.exitOpened, item.position);
  }

  void _endIfDecided() {
    final (x, y) = (player.position.x.floor(), player.position.y.floor());
    final catcher = hunters
        .where((hunter) => _brain.catches(hunter, player))
        .firstOrNull;
    if (catcher != null) {
      status = WorldStatus.caught;
      caughtBy = catcher.profile;
      _emit(GameEventType.caught, player.position);
    } else if (isExitOpen && grid.tileAt(x, y) == TileType.exit) {
      status = WorldStatus.escaped;
    }
  }

  void _makeNoise(Vector2 position, double loudness) {
    if (loudness > 0) _noises.add((position: position, loudness: loudness));
  }

  void _emit(GameEventType type, Vector2 position) =>
      _events.add(GameEvent(type, position.clone()));
}
