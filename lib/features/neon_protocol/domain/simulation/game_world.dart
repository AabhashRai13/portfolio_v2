import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/checkpoint.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/cover.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/furniture.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_population.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shoulder_eye.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

export 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart'
    show Interaction;

enum WorldStatus { running, caught, escaped }

/// How much the hunters know of the player.
enum Awareness { unnoticed, suspicious, spotted, chased }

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
    eye.settle(player, grid);
  }

  /// The level again for a player who was [caught] in it. He goes on from
  /// his last checkpoint, and the clock and the count of catches run on.
  /// Without a checkpoint he starts afresh.
  factory GameWorld.retrying(GameWorld caught, {math.Random? random}) {
    final world = GameWorld(caught.level, random: random);
    final checkpoint = caught.checkpoint;
    if (checkpoint == null) return world;
    return world
      .._goOnFrom(checkpoint)
      ..elapsed = caught.elapsed
      ..timesCaught = caught.timesCaught;
  }

  static const double _longestStep = 0.05;
  static const double _pickupReach = 0.6;
  static const double _doorLoudness = 4;
  static const double _ballLoudness = 8;
  static const double _callLoudness = 16;
  static const double _hearingRange = 7;
  static const double _secondsOnAir = 8;
  static const double _secondsOfARemark = 3;

  /// Heard all over the school.
  static const double _alarmLoudness = 60;
  static const double _secondsBetweenRings = 1.6;
  static const double _extinguisherLoudness = 5;

  /// How many times a teacher marches the player off before he has had
  /// enough, and what each one costs on the clock.
  static const int detentionsAllowed = 2;
  static const double _secondsInDetention = 30;
  static const double _hurtOfBeingDraggedOut = 30;

  /// A little more than his body, so that a near miss still counts.
  static const double _ballReach = Hunter.radius + 0.1;

  final LevelDefinition level;
  final LevelGrid grid;
  late final Player player;
  late final List<Hunter> hunters;
  late final List<Pickup> pickups;
  late final List<Errand> remainingErrands;
  final List<ThrownBall> balls = [];

  /// Where the player is watched from while he is not hiding.
  final ShoulderEye eye = ShoulderEye();
  final Haze haze = Haze();
  late final Cover cover = Cover(grid, propsOf(level, grid));
  double elapsed = 0;
  int timesCaught = 0;
  WorldStatus status = WorldStatus.running;

  /// Set whenever an errand is done.
  Checkpoint? checkpoint;

  /// How many the player has been given since he last started or tried
  /// again.
  int detentions = 0;
  double secondsSinceDetention = double.infinity;

  /// Whoever ended it, once the player is caught.
  HunterProfile? caughtBy;

  final math.Random _random;
  late final Fixtures _fixtures = Fixtures(grid);
  late final HunterBrain _brain = HunterBrain(grid, _random, haze, cover);
  late final Attacks _attacks = Attacks(grid);
  HunterProfile? _lastToHurtHim;
  Vector2? _ringingAlarm;
  double _nextRing = 0;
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

  /// The shots from a slingshot that are in the air.
  List<Stone> get stones => _attacks.stones;

  bool get _canBeDetained =>
      level.detention != null && detentions < detentionsAllowed;

  Interaction? get availableInteraction => _fixtures.availableTo(player);

  /// How close the player is to being recognised, from 0 to 1.
  double get danger =>
      hunters.fold(0, (most, hunter) => math.max(most, hunter.suspicion));

  ReportCard get report => ReportCard.of(
    seconds: elapsed,
    timesCaught: timesCaught,
    parSeconds: level.parSeconds,
  );

  Awareness get awareness {
    if (hunters.any((hunter) => hunter.isChasing)) return Awareness.chased;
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
    haze.update(time);
    secondsSinceDetention += time;
    _movePlayer(intent, time);
    eye.follow(player, grid, time);
    if (intent.throwBall) _throwBall();
    if (intent.interact) _interact();
    _ringAlarm();
    _updateBalls(time);
    _updateDoors(time);
    _updateHunters(time);
    _updateAttacks(time);
    _collectPickups();
    _endIfDecided();
    intent.clearOneShots();
  }

  void _movePlayer(PlayerIntent intent, double dt) {
    player.move(intent, grid, dt);
    final muffling = haze.loudnessShare(underRoof: _isUnderRoof(player));
    _makeNoise(player.position, player.loudness * muffling);
    _pressToTheWall(dt);
  }

  /// A player who holds still against a wall turns his back to it.
  void _pressToTheWall(double dt) {
    if (player.isMoving) return;
    final away = cover.wallBehind(player);
    if (away != null) player.turnBodyTowards(math.atan2(away.y, away.x), dt);
  }

  bool _isUnderRoof(Player player) =>
      grid.isRoofed(player.position.x.floor(), player.position.y.floor());

  void _throwBall() {
    if (player.balls == 0 || player.isHiding) return;
    final target = eye.targetOf(player, grid, hunters);
    player.throwBall();
    balls.add(
      ThrownBall(
        from: player.position,
        target: target.position,
        targetHeight: target.height,
        facing: player.angle,
      ),
    );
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
        eye.settle(player, grid);
        _emit(GameEventType.leftHiding, player.position);
      case Interaction.openDoor:
        if (player.pace != Pace.creep) {
          _makeNoise(_fixtures.facedCentre, _doorLoudness);
        }
      case Interaction.soundAlarm:
        _soundAlarm();
      case Interaction.useExtinguisher:
        _burstExtinguisher();
      case Interaction.drink:
        _emit(GameEventType.itemTaken, _fixtures.facedCentre);
      case null:
        break;
    }
  }

  /// Brings everybody to where the player stood, and the water down on all
  /// of them.
  void _soundAlarm() {
    haze.startSprinklers();
    _ringingAlarm = _fixtures.facedCentre;
    _nextRing = elapsed;
    _makeNoise(player.position.clone(), _alarmLoudness);
    _say(
      const Message('Rice', 'Fire drill. Everybody out.'),
      seconds: _secondsOfARemark,
    );
  }

  void _ringAlarm() {
    final alarm = _ringingAlarm;
    if (alarm == null || elapsed < _nextRing) return;
    if (!haze.sprinklersAreOn) {
      _ringingAlarm = null;
      return;
    }
    _nextRing = elapsed + _secondsBetweenRings;
    _emit(GameEventType.alarmRang, alarm);
  }

  /// Hides the player where he stands, and blinds whoever is upon him.
  void _burstExtinguisher() {
    haze.burst(player.position);
    for (final hunter in hunters) {
      final isInTheBurst =
          hunter.position.distanceTo(player.position) < PowderCloud.radius &&
          hasLineOfSight(grid, player.position, hunter.position);
      if (isInTheBurst && !hunter.isStunned) _brain.stun(hunter);
    }
    _makeNoise(player.position.clone(), _extinguisherLoudness);
    _emit(GameEventType.extinguisherBurst, player.position);
  }

  void _updateBalls(double dt) {
    for (final ball in balls) {
      final hasBounced = ball.update(dt, grid);
      if (hasBounced) {
        _makeNoise(ball.position, _ballLoudness);
        _emit(GameEventType.ballBounced, ball.position);
      }
      _strikeWhoeverIsInTheWay(ball);
    }
    balls.removeWhere((ball) {
      if (!ball.isAtRest) return false;
      pickups.add(Pickup(type: PickupType.ball, position: ball.position));
      return true;
    });
  }

  /// A hit puts a hunter out of action for a while, and is heard like any
  /// other bounce. One who is out already only stops the ball.
  void _strikeWhoeverIsInTheWay(ThrownBall ball) {
    final struck = hunters
        .where(
          (hunter) => ball.strikes(
            hunter.position,
            within: _ballReach,
            tall: Hunter.height,
          ),
        )
        .firstOrNull;
    if (struck == null) return;
    ball.glanceOff(struck.position);
    if (struck.isStunned) return;
    _brain.stun(struck);
    _makeNoise(struck.position, _ballLoudness);
    _emit(GameEventType.ballHit, struck.position);
    _say(_remarkOnHitting(struck.profile), seconds: _secondsOfARemark);
  }

  static Message _remarkOnHitting(HunterProfile hunter) => Message(
    'Rice',
    hunter.isStaff ? 'Sorry, sir!' : 'Have that, ${hunter.fullName}.',
  );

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
      final wasChasing = hunter.isChasing;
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
      if (hunter.isChasing && !wasChasing) {
        _emit(GameEventType.chaseBegan, hunter.position);
      }
      if (hunter.profile.callsTheOthers) _callOnFirstSight(hunter);
    }
  }

  void _updateAttacks(double dt) => _attacks.update(
    hunters,
    player,
    dt,
    onStrike: (hunter) => _emit(
      hunter.profile.weapon!.shoots
          ? GameEventType.stoneShot
          : GameEventType.weaponSwung,
      hunter.position,
    ),
    onBlow: _hurt,
  );

  void _hurt(Blow blow) {
    player.hurt(blow.damage);
    _lastToHurtHim = blow.by;
    _emit(GameEventType.playerHurt, player.position);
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
    _say(remainingErrands.removeAt(errand).reply, seconds: _secondsOnAir);
    checkpoint = Checkpoint(
      position: player.position.clone(),
      angle: player.angle,
      itemsHeld: _itemsHeld,
      balls: player.balls,
    );
    if (isExitOpen) _emit(GameEventType.exitOpened, item.position);
  }

  Set<PickupType> get _itemsHeld => {
    for (final errand in level.errands)
      if (!remainingErrands.contains(errand)) errand.item,
  };

  void _goOnFrom(Checkpoint from) {
    checkpoint = from;
    player
      ..position = from.position.clone()
      ..angle = from.angle
      ..heading = from.angle
      ..balls = from.balls;
    remainingErrands.removeWhere(
      (errand) => from.itemsHeld.contains(errand.item),
    );
    for (final pickup in pickups) {
      if (from.itemsHeld.contains(pickup.type)) pickup.collected = true;
    }
    eye.settle(player, grid);
  }

  void _say(Message message, {required double seconds}) {
    _lastMessage = message;
    _messageEnds = elapsed + seconds;
  }

  void _endIfDecided() {
    final (x, y) = (player.position.x.floor(), player.position.y.floor());
    final holder = hunters
        .where((hunter) => _brain.catches(hunter, player))
        .firstOrNull;
    if (player.health <= 0) {
      _end(_lastToHurtHim);
    } else if (holder != null) {
      _punish(holder);
    } else if (isExitOpen && grid.tileAt(x, y) == TileType.exit) {
      status = WorldStatus.escaped;
    }
  }

  /// The Head expels on the spot and a teacher gives detention while he has
  /// the patience. The rivals leave it to what they brought with them, and
  /// only fetch a hidden player out.
  void _punish(Hunter holder) {
    switch (holder.profile.punishment) {
      case Punishment.expulsion:
        _end(holder.profile);
      case Punishment.detention when _canBeDetained:
        _detain(holder);
      case Punishment.detention:
        _end(holder.profile);
      case Punishment.beating:
        if (player.isHiding) _dragOut(holder);
    }
  }

  void _end(HunterProfile? by) {
    status = WorldStatus.caught;
    timesCaught++;
    caughtBy = by;
    _emit(GameEventType.caught, player.position);
  }

  /// Costs a catch and half a minute, and leaves the player in the room
  /// that the level keeps for it with everybody back at their business.
  void _detain(Hunter teacher) {
    final (:x, :y) = level.detention!;
    detentions++;
    timesCaught++;
    elapsed += _secondsInDetention;
    secondsSinceDetention = 0;
    player
      ..leaveHiding()
      ..position = Vector2(x + 0.5, y + 0.5)
      ..pitch = 0;
    eye.settle(player, grid);
    for (final hunter in hunters) {
      _brain.sendBack(hunter);
    }
    teacher.position = teacher.home.clone();
    stones.clear();
    _say(
      Message(teacher.profile.fullName, _detentionWords),
      seconds: _secondsOnAir,
    );
    _emit(GameEventType.detentionGiven, player.position);
  }

  String get _detentionWords => detentions < detentionsAllowed
      ? 'Detention, Rice. Sit there and think about it.'
      : 'Detention again. Once more and it is the Head’s office.';

  void _dragOut(Hunter rival) {
    player.leaveHiding();
    eye.settle(player, grid);
    _brain.setOn(rival, player);
    _hurt((by: rival.profile, damage: _hurtOfBeingDraggedOut));
    _emit(GameEventType.leftHiding, player.position);
  }

  void _makeNoise(Vector2 position, double loudness) {
    if (loudness > 0) _noises.add((position: position, loudness: loudness));
  }

  void _emit(GameEventType type, Vector2 position) =>
      _events.add(GameEvent(type, position.clone()));
}
