import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/changes_of_mind.dart';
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
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shoulder_eye.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/spilt_marbles.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_duster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/wall_lean.dart';
import 'package:vector_math/vector_math.dart';

export 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart'
    show Interaction;

enum WorldStatus { running, caught, escaped }

/// How much the hunters know of the player.
enum Awareness { unnoticed, suspicious, spotted, chased }

class GameWorld {
  GameWorld(LevelDefinition level, {math.Random? random})
    : this._(level, random: random);

  GameWorld._(
    this.level, {
    Map<HunterProfile, int> roundsGiven = const {},
    math.Random? random,
  }) : grid = LevelGrid.parse(
         level.rows,
         isIndoors: !level.theme.isOutdoors,
       ),
       _random = random ?? math.Random() {
    final population = LevelPopulation(
      grid,
      rounds: level.rounds,
      roundsGiven: roundsGiven,
      random: _random,
    );
    player = population.player;
    hunters = population.hunters;
    pickups = population.pickups;
    remainingErrands = [...level.errands];
    eye.settle(player, grid);
  }

  /// The level again for a player who was [caught] in it. He goes on from
  /// his last checkpoint, and the clock and the counts for his report run on.
  /// Without a checkpoint he starts afresh. Either way he does not repeat
  /// what he has said already, and the hunters keep the rounds that he has
  /// learned.
  factory GameWorld.retrying(GameWorld caught, {math.Random? random}) {
    final world = GameWorld._(
      caught.level,
      roundsGiven: {
        for (final hunter in caught.hunters) hunter.profile: ?hunter.roundIndex,
      },
      random: random,
    )..met.addAll(caught.met);
    final checkpoint = caught.checkpoint;
    if (checkpoint == null) return world;
    return world
      .._goOnFrom(checkpoint)
      ..elapsed = caught.elapsed
      ..timesCaught = caught.timesCaught
      ..detentionsInAll = caught.detentionsInAll
      ..blowsTaken = caught.blowsTaken
      ..chases = caught.chases
      ..teachersHit = caught.teachersHit
      ..teachersShoved = caught.teachersShoved
      ..alarmsSounded = caught.alarmsSounded;
  }

  /// In seconds. A longer frame moves the world no further than this.
  static const double longestStep = 0.05;
  static const double _pickupReach = 0.6;

  /// Across the edge of the desk that something lies on.
  static const double _reachOntoFurniture = 0.9;
  static const double _doorLoudness = 4;
  static const double _ballLoudness = 8;
  static const double _marblesLoudness = 3;
  static const double _fallLoudness = 8;
  static const double _callLoudness = 16;
  static const double _hearingRange = 7;
  static const int _mostHuntersHeard = 3;
  static const double _secondsOnAir = 8;
  static const double _secondsOfARemark = 3;
  static const double _secondsOfTheRota = 5;

  /// How many cells away Rice can tell who somebody is.
  static const double _recognisingRange = 10;

  /// Radians to either side of where Rice faces. The screen shows less than
  /// he sees.
  static const double _halfHisView = 1;
  static const double _halfTheScreen = 0.5;

  /// Heard all over the school.
  static const double _alarmLoudness = 60;
  static const double _secondsBetweenRings = 3;
  static const double _weightOfAStepAtAWalk = 0.55;
  static const double _powderLoudness = 5;
  static const double _armsLength = 1.2;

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
  final List<ThrownDuster> dusters = [];
  final List<SpiltMarbles> marbles = [];

  /// Where the player is watched from while he is not hiding.
  final ShoulderEye eye = ShoulderEye();
  final Haze haze = Haze();
  late final Cover cover = Cover(grid, propsOf(level, grid));
  double elapsed = 0;
  int timesCaught = 0;

  /// Those that he walked away from. The ones that finish him are part of
  /// being caught.
  int blowsTaken = 0;
  int chases = 0;
  int teachersHit = 0;
  int teachersShoved = 0;
  int alarmsSounded = 0;
  WorldStatus status = WorldStatus.running;

  /// Set whenever an errand is done.
  Checkpoint? checkpoint;

  /// How many the player has been given since he last started or tried
  /// again.
  int detentions = 0;
  int detentionsInAll = 0;
  double secondsSinceDetention = double.infinity;

  /// Those whom Rice has already had something to say about.
  final Set<HunterProfile> met = {};

  /// Whoever ended it, once the player is caught.
  HunterProfile? caughtBy;

  final math.Random _random;
  late final Fixtures _fixtures = Fixtures(
    grid,
    rotas: level.dressing.cellsWith(WallDecor.rota),
  );
  late final HunterBrain _brain = HunterBrain(grid, _random, haze, cover);
  late final WallLean _lean = WallLean(grid);
  late final Attacks _attacks = Attacks(grid);
  final ChangesOfMind _changesOfMind = ChangesOfMind();
  HunterProfile? _lastToHurtHim;

  /// Since the attempt began, or since he last drank them off.
  int _blowsHeStillFeels = 0;
  Vector2? _ringingAlarm;
  double _nextRing = 0;
  final List<Noise> _noises = [];

  /// Made after the hunters had listened, so heard on the next step.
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
  /// A hiding place in a wall counts as part of where he got in from.
  String? get location {
    final place = player.hidingEntrance ?? player.position;
    return level.areaAt(place.x.floor(), place.y.floor())?.name;
  }

  Message? get message => elapsed < _messageEnds ? _lastMessage : null;

  /// The shots from a slingshot that are in the air.
  List<Stone> get stones => _attacks.stones;

  bool get _canBeDetained =>
      level.detention != null && detentions < detentionsAllowed;

  /// The rota has to wait for whoever is speaking.
  Interaction? get availableInteraction {
    final interaction = _fixtures.availableTo(player);
    final mustWait = interaction == Interaction.readRota && message != null;
    return mustWait ? null : interaction;
  }

  /// Whether there is a wall to lean on, and somebody about to keep out of
  /// the way of.
  bool get isWorthLeaning =>
      !player.isLeaning && _lean.isInReachOf(player) && hunters.any(isAwareOf);

  /// Whether he is ready to push somebody off, and somebody is near enough.
  bool get isWorthShoving => player.canShove && hunters.any(_isAtArmsLength);

  bool _isAtArmsLength(Hunter hunter) =>
      !hunter.isHelpless &&
      _distanceTo(hunter) <= _armsLength &&
      hasLineOfSight(grid, player.position, hunter.position);

  /// Whether somebody stands at a hiding place with an ear to it while the
  /// player is in one.
  bool get isListenedFor =>
      player.isHiding &&
      hunters.any((hunter) => hunter.state == HunterState.listening);

  /// How close the player is to being recognised, from 0 to 1.
  double get danger =>
      hunters.fold(0, (most, hunter) => math.max(most, hunter.suspicion));

  ReportCard get report => ReportCard.of(
    seconds: elapsed,
    parSeconds: level.parSeconds,
    timesCaught: timesCaught,
    blowsTaken: blowsTaken,
    chases: chases,
    detentions: detentionsInAll,
    teachersHit: teachersHit,
    teachersShoved: teachersShoved,
    alarmsSounded: alarmsSounded,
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
  bool isAwareOf(Hunter hunter) => _isInEarshot(hunter) || _isInView(hunter);

  bool _isInView(Hunter hunter, {double within = _halfHisView}) =>
      player.bearingOf(hunter.position - player.position).abs() < within &&
      hasLineOfSight(grid, player.position, hunter.position);

  List<GameEvent> takeEvents() {
    if (_events.isEmpty) return const [];
    final events = _events;
    _events = [];
    return events;
  }

  void step(double dt, PlayerIntent intent) {
    if (status != WorldStatus.running) return;
    final time = math.min(dt, longestStep);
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
    if (intent.spillMarbles) _spillMarbles();
    if (intent.throwDuster) _throwDuster();
    if (intent.shove) _shove();
    if (intent.interact) _interact();
    _ringAlarm();
    _updateBalls(time);
    _updateDusters(time);
    _updateDoors(time);
    _updateHunters(time);
    _bringDownWhoeverIsOnTheMarbles();
    _updateAttacks(time);
    _collectPickups();
    _endIfDecided();
    _remarkOnWhatHeSees();
    _tellChangesOfMind();
    intent.clearOneShots();
  }

  void _tellChangesOfMind() {
    final wasPursued = _changesOfMind.isPursuitOn;
    _changesOfMind.tell(
      hunters,
      playerPosition: player.position,
      events: _events,
    );
    if (!wasPursued && _changesOfMind.isPursuitOn) chases++;
  }

  void _movePlayer(PlayerIntent intent, double dt) {
    final steps = player.bobPhase ~/ Player.heardStride;
    if (intent.lean) _lean.toggle(player);
    player.move(
      intent,
      grid,
      dt,
      guidedAlong: player.isLeaning ? _lean.guide(player, intent, dt) : null,
      mustCrouch: _lean.isBehindLowThing(player),
    );
    final hasStepped = player.bobPhase ~/ Player.heardStride > steps;
    if (hasStepped && player.loudness > 0) {
      _emit(
        GameEventType.ownFootstep,
        player.position,
        weight: player.isRunning ? 1 : _weightOfAStepAtAWalk,
      );
    }
    final muffling = haze.loudnessShare(underRoof: _isUnderRoof(player));
    _makeNoise(player.position, player.loudness * muffling);
  }

  bool _isUnderRoof(Player player) =>
      grid.isRoofed(player.position.x.floor(), player.position.y.floor());

  void _throwBall() {
    if (player.balls == 0 || !_hasRoomToUseHisArms) return;
    balls.add(_flightFromHisHand());
    player.throwBall();
    _emit(GameEventType.ballThrown, player.position);
  }

  void _throwDuster() {
    if (player.dusters == 0 || !_hasRoomToUseHisArms) return;
    dusters.add(ThrownDuster(_flightFromHisHand()));
    player.throwDuster();
    _emit(GameEventType.dusterThrown, player.position);
  }

  bool get _hasRoomToUseHisArms => !player.isHiding && !player.isTuckedUnder;

  /// To whatever the middle of the view is on.
  ThrownBall _flightFromHisHand() {
    final target = eye.targetOf(player, grid, hunters);
    return ThrownBall(
      from: player.position,
      target: target.position,
      targetHeight: target.height,
      facing: player.angle,
    );
  }

  /// At his own feet, which whoever is after him comes to next.
  void _spillMarbles() {
    if (player.marbles == 0 || !_hasRoomToUseHisArms) return;
    player.marbles--;
    marbles.add(SpiltMarbles(player.position));
    _makeNoise(player.position.clone(), _marblesLoudness);
    _emit(GameEventType.marblesSpilt, player.position);
  }

  void _bringDownWhoeverIsOnTheMarbles() {
    for (final spilt in marbles) {
      hunters
          .where((hunter) => !hunter.isStunned && spilt.bringDown(hunter))
          .forEach(_fallOver);
    }
  }

  void _fallOver(Hunter hunter) {
    _brain.stun(hunter);
    _calls.add((position: hunter.position.clone(), loudness: _fallLoudness));
    _emit(GameEventType.fellOver, hunter.position, hunter: hunter.profile);
    _say(_remarkOnAFall(hunter.profile), seconds: _secondsOfARemark);
  }

  static Message _remarkOnAFall(HunterProfile hunter) => Message(
    'Rice',
    'Mind the marbles, ${hunter.isStaff ? 'sir' : hunter.fullName}.',
  );

  /// All round him, so that he need not turn to whoever is at his back.
  /// One that meets nobody costs him as much breath.
  void _shove() {
    if (!player.canShove) return;
    hunters.where(_isAtArmsLength).toList().forEach(_shoveBack);
    player.shove();
  }

  void _shoveBack(Hunter hunter) {
    _brain.shoveBack(hunter, player);
    if (hunter.profile.isStaff) teachersShoved++;
    _emit(GameEventType.shoved, hunter.position, hunter: hunter.profile);
  }

  void _interact() {
    switch (_fixtures.operate(player)) {
      case Interaction.hide:
        _lean.letGo(player);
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
        if (!player.isLow) _makeNoise(_fixtures.facedCentre, _doorLoudness);
      case Interaction.soundAlarm:
        _soundAlarm();
      case Interaction.useExtinguisher:
        _burstExtinguisher();
      case Interaction.drink:
        _blowsHeStillFeels = 0;
        _emit(GameEventType.itemTaken, _fixtures.facedCentre);
      case Interaction.readRota:
        _readTheRota();
      case null:
        break;
    }
  }

  void _readTheRota() {
    if (message != null) return;
    _say(
      rotaRemark(
        stroudsRound: _roundOf(HunterProfile.stroud),
        grimsbysRound: _roundOf(HunterProfile.grimsby),
      ),
      seconds: _secondsOfTheRota,
    );
  }

  int? _roundOf(HunterProfile profile) => hunters
      .where((hunter) => hunter.profile == profile)
      .firstOrNull
      ?.roundIndex;

  /// Brings everybody to where the player stood, and the water down on all
  /// of them.
  void _soundAlarm() {
    alarmsSounded++;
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
    _fillWithPowder(player.position);
    _emit(GameEventType.extinguisherBurst, player.position);
  }

  void _fillWithPowder(Vector2 place) {
    haze.burst(place);
    for (final hunter in hunters) {
      final isInTheBurst =
          hunter.position.distanceTo(place) < PowderCloud.radius &&
          hasLineOfSight(grid, place, hunter.position);
      if (isInTheBurst && !hunter.isStunned) _brain.stun(hunter);
    }
    _makeNoise(place.clone(), _powderLoudness);
  }

  void _updateDusters(double dt) => dusters.removeWhere((duster) {
    final hasComeDown = duster.update(dt, grid);
    if (!hasComeDown && !_isStoppedBySomebody(duster)) return false;
    _fillWithPowder(duster.position);
    _emit(GameEventType.dusterBurst, duster.position);
    return true;
  });

  bool _isStoppedBySomebody(ThrownDuster duster) => hunters.any(
    (hunter) => duster.strikes(
      hunter.position,
      within: _ballReach,
      tall: Hunter.height,
    ),
  );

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
    if (struck.profile.isStaff) teachersHit++;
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

  void _updateHunters(double dt) {
    for (final hunter in hunters) {
      hunter.remember();
    }
    for (final hunter in hunters) {
      _brain.update(
        hunter,
        player: player,
        others: hunters,
        noises: _noises,
        dt: dt,
      );
      if (hunter.profile.callsTheOthers) _callOnFirstSight(hunter);
    }
    _tellFootsteps();
  }

  /// Only the nearest walkers' steps are heard, so that they tell the player
  /// where the closest danger is.
  void _tellFootsteps() {
    if (!hunters.any((hunter) => hunter.hasTakenAStep)) return;
    final walkers = hunters.where((hunter) => hunter.hasMoved);
    for (final hunter in _nearestInEarshot(walkers)) {
      if (!hunter.hasTakenAStep) continue;
      _emit(
        GameEventType.footstep,
        hunter.position,
        hunter: hunter.profile,
        weight: hunter.isChasing ? 1 : _weightOfAStepAtAWalk,
      );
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
    blowsTaken++;
    _blowsHeStillFeels++;
    _lastToHurtHim = blow.by;
    _emit(GameEventType.playerHurt, player.position);
  }

  Iterable<Hunter> _nearestInEarshot(Iterable<Hunter> walkers) {
    final nearestFirst = walkers.where(_isInEarshot).toList()
      ..sort((a, b) => _distanceTo(a).compareTo(_distanceTo(b)));
    return nearestFirst.take(_mostHuntersHeard);
  }

  bool _isInEarshot(Hunter hunter) => _distanceTo(hunter) <= _hearingRange;

  double _distanceTo(Hunter hunter) =>
      hunter.position.distanceTo(player.position);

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
      if (pickup.collected || !_isInReach(pickup)) continue;
      pickup.type.isForThePocket ? _pocket(pickup) : _takeItem(pickup);
    }
  }

  bool _isInReach(Pickup pickup) {
    final Vector2(:x, :y) = pickup.position;
    final reach = grid.tileAt(x.floor(), y.floor()).isLow
        ? _reachOntoFurniture
        : _pickupReach;
    return pickup.position.distanceTo(player.position) <= reach;
  }

  void _pocket(Pickup pickup) {
    if (!player.hasRoomFor(pickup.type)) return;
    pickup.collected = true;
    player.pocket(pickup.type);
    _emit(GameEventType.ballTaken, pickup.position);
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
      marbles: player.marbles,
      dusters: player.dusters,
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
      ..balls = from.balls
      ..marbles = from.marbles
      ..dusters = from.dusters;
    remainingErrands.removeWhere(
      (errand) => from.itemsHeld.contains(errand.item),
    );
    for (final pickup in pickups) {
      if (from.itemsHeld.contains(pickup.type)) pickup.collected = true;
    }
    eye.settle(player, grid);
  }

  /// Whatever he has to say waits until nobody else is speaking.
  void _remarkOnWhatHeSees() {
    if (status != WorldStatus.running) return;
    if (message != null || player.isHiding) return;
    final stranger = hunters.where(_isSeenForTheFirstTime).firstOrNull;
    if (stranger == null) return;
    met.add(stranger.profile);
    _say(remarkOnSeeing(stranger.profile), seconds: _secondsOfARemark);
  }

  bool _isSeenForTheFirstTime(Hunter hunter) =>
      !met.contains(hunter.profile) &&
      !hunter.state.isEngaged &&
      _distanceTo(hunter) <= _recognisingRange &&
      _isInView(hunter, within: _halfTheScreen);

  void _say(Message message, {required double seconds}) {
    _lastMessage = message;
    _messageEnds = elapsed + seconds;
  }

  void _endIfDecided() {
    final (x, y) = (player.position.x.floor(), player.position.y.floor());
    final holder = hunters.where(_keepsHoldOfHim).firstOrNull;
    if (player.health <= 0) {
      blowsTaken -= _blowsHeStillFeels;
      _end(_lastToHurtHim);
    } else if (holder != null) {
      _punish(holder);
    } else if (isExitOpen && grid.tileAt(x, y) == TileType.exit) {
      status = WorldStatus.escaped;
    }
  }

  /// The rivals leave it to what they brought with them, and only fetch a
  /// hidden player out.
  bool _keepsHoldOfHim(Hunter hunter) =>
      (player.isHiding ||
          player.isTuckedUnder ||
          hunter.profile.punishment != Punishment.beating) &&
      _brain.catches(hunter, player);

  /// The Head expels on the spot and a teacher gives detention while he has
  /// the patience.
  void _punish(Hunter holder) {
    switch (holder.profile.punishment) {
      case Punishment.expulsion:
        _end(holder.profile);
      case Punishment.detention when _canBeDetained:
        _detain(holder);
      case Punishment.detention:
        _end(holder.profile);
      case Punishment.beating:
        _dragOut(holder);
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
    detentionsInAll++;
    timesCaught++;
    elapsed += _secondsInDetention;
    secondsSinceDetention = 0;
    player
      ..standAt(Vector2(x + 0.5, y + 0.5))
      ..pitch = 0;
    eye.settle(player, grid);
    for (final hunter in hunters) {
      _brain.sendBack(hunter);
    }
    _changesOfMind.forget(hunters);
    _calls.clear();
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
    if (player.isTuckedUnder) player.standAt(rival.position.clone());
    eye.settle(player, grid);
    _brain.setOn(rival, player);
    _hurt((by: rival.profile, damage: _hurtOfBeingDraggedOut));
    _emit(GameEventType.leftHiding, player.position);
  }

  void _makeNoise(Vector2 position, double loudness) {
    if (loudness > 0) _noises.add((position: position, loudness: loudness));
  }

  void _emit(
    GameEventType type,
    Vector2 position, {
    HunterProfile? hunter,
    double weight = 1,
  }) => _events.add(
    GameEvent(type, position.clone(), hunter: hunter, weight: weight),
  );
}
