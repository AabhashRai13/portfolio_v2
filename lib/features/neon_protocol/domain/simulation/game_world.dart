import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/aimed_throw.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/changes_of_mind.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/checkpoint.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/cover.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/furniture.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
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
import 'package:my_portfolio/features/neon_protocol/domain/simulation/small_talk.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/spilt_marbles.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_duster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/wall_lean.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/way_on.dart';
import 'package:vector_math/vector_math.dart';

export 'package:my_portfolio/features/neon_protocol/domain/simulation/fixtures.dart'
    show Interaction;

enum WorldStatus { running, caught, escaped }

/// How much the hunters know of the player.
enum Awareness { unnoticed, suspicious, spotted, chased }

/// How well the player is kept from the eyes of whoever is near him.
enum Concealment {
  /// In a hiding place.
  hidden,

  /// Where none of them would see him, whichever way they looked.
  outOfSight,

  /// In view of somebody, but harder to make out than a boy on his feet.
  keepingLow,
  exposed,
}

/// What it means for the player that somebody has gone to look at a ball.
enum Opening {
  /// Nobody looks his way, and nobody stands in it.
  clear,

  /// Whoever went is about to come past him, or somebody else is about.
  notYet,

  /// The ball has brought him to where the player has to go.
  inTheWay,
}

typedef Distraction = ({HunterProfile of, Opening opening});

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
      firstStops: level.firstStops,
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
    );
    world.met.addAll(caught.met);
    world.said.addAll(caught.said);
    final checkpoint = caught.checkpoint;
    if (checkpoint == null) return world;
    return world
      .._goOnFrom(checkpoint)
      ..elapsed = caught.elapsed
      ..timesCaught = caught.timesCaught
      ..detentionsInAll = caught.detentionsInAll
      ..blowsTaken = caught.blowsTaken
      ..chases = caught.chases
      ..closeShaves = caught.closeShaves
      ..feats.carryOnFrom(caught.feats)
      ..decoys = caught.decoys
      ..rivalsSentPacking = caught.rivalsSentPacking
      ..hasFoughtBack = caught.hasFoughtBack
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

  /// How many cells off the player hears somebody walk.
  static const double hearingRange = 7;
  static const int _mostHuntersHeard = 3;
  static const double _secondsOnAir = 8;
  static const double _secondsOfARemark = 3;
  static const double _secondsOfTheRota = 5;

  /// How long he looks about him before he says where he is going.
  static const double _secondsBeforeTheOpening = 3.5;

  /// How long the player is told what began a chase.
  static const double _secondsOfAnUndoing = 5;
  static const double _secondsOfATriumph = 2.4;

  /// How near its keeper has to come to see that something is gone, and how
  /// long the player has to get away with it first.
  static const double _missesFrom = 3.5;
  static const double _secondsBeforeItIsMissed = 5;

  /// How near somebody has to be for the player's skin to crawl.
  static const double _tooNearForComfort = 5;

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

  /// How near his feet somebody on the way to a ball comes past the player.
  static const double _tooNearHisWay = 1.8;
  static const int _cellsOfTheWayWatched = 12;
  static const double _tooNearForAThrow = 2.6;

  /// How long the way has to stay as it is before Rice says so, unless it is
  /// a warning.
  static const double _secondsToBeSureOfTheWay = 0.4;
  static const double _aimedStep = 1 / 60;
  static const int _mostAimedSteps = 120;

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

  /// What would come of letting go, while he takes aim.
  AimedThrow? aimedThrow;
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

  /// How often somebody who nearly had him gave him up.
  int closeShaves = 0;
  final Feats feats = Feats();
  double _triumphedAt = double.negativeInfinity;

  /// What has been taken that its keeper has yet to miss, and where from.
  final Map<HunterProfile, ({Vector2 place, double since})> _notYetMissed = {};

  /// How often somebody went to look at a noise that he made to draw them.
  int decoys = 0;

  /// How often a teacher took a rival off his heels.
  int rivalsSentPacking = 0;

  /// Whether he has laid hands on anybody, or anything on them.
  bool hasFoughtBack = false;

  /// Whether he found the back way and left by it.
  bool hasLeftByTheBackWay = false;
  bool hasTheOpener = false;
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

  /// Those whom Rice has already had something to say about, and what else
  /// he has said that he says only once.
  final Set<HunterProfile> met = {};
  final Set<Aside> said = {};

  /// Whoever ended it, once the player is caught.
  HunterProfile? caughtBy;

  /// How the chase that is on came about, or how he was caught.
  Undoing? undoing;
  double _undoneAt = double.negativeInfinity;
  bool _hasSaidTheOpening = false;

  Distraction? _distraction;
  double _secondsDistracted = 0;

  final math.Random _random;
  late final Fixtures _fixtures = Fixtures(
    grid,
    rotas: level.dressing.cellsWith(WallDecor.rota),
  );
  late final WayOn _wayOn = WayOn(grid);
  late final WayOn _wayToTheBall = WayOn(grid);
  late final Cell? _exit = grid.cellsOf(TileType.exit).firstOrNull;
  late final HunterBrain _brain = HunterBrain(grid, _random, haze, cover);
  late final WallLean _lean = WallLean(grid);
  late final SmallTalk _smallTalk = SmallTalk(grid, _random);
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

  /// Whether he has what opens the back way, and everything that he came
  /// for but what it spares him.
  bool get isBackWayOpen {
    final backWay = level.backWay;
    return backWay != null &&
        hasTheOpener &&
        remainingErrands.every((errand) => errand.item == backWay.insteadOf);
  }

  bool isOpen(TileType wayOut) => switch (wayOut) {
    TileType.exit => isExitOpen,
    TileType.sideGate => isBackWayOpen,
    _ => false,
  };

  String get objective {
    if (isExitOpen) return 'Get to the ${level.exit}';
    final errand = remainingErrands.first.objective;
    return isBackWayOpen
        ? '$errand, or leave by the ${level.backWay!.exit}'
        : errand;
  }

  /// The objective in as few words as the level has for it.
  String get objectiveTitle {
    if (isExitOpen) return objective;
    final errand = remainingErrands.first.title ?? objective;
    return isBackWayOpen ? '$errand, or the ${level.backWay!.exit}' : errand;
  }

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

  /// How well he is kept from whoever is about, which is nobody's business
  /// while nobody is.
  Concealment? get concealment {
    if (player.isHiding) return Concealment.hidden;
    final near = hunters.where(isAwareOf);
    if (near.isEmpty) return null;
    if (!near.any((hunter) => _brain.couldSee(hunter, player))) {
      return Concealment.outOfSight;
    }
    return player.isLow || player.isLeaning
        ? Concealment.keepingLow
        : Concealment.exposed;
  }

  /// Whether a player in a hiding place could come out with nobody the
  /// wiser.
  bool get isCoastClear {
    final entrance = player.hidingEntrance;
    return entrance != null &&
        hunters.every(
          (hunter) =>
              !hunter.isAlert &&
              !_isInEarshot(hunter) &&
              !_brain.couldSeePlace(hunter, entrance),
        );
  }

  /// Whoever has gone to look at a ball, if somebody has, the nearest first.
  /// The way is not clear until it has been so for a moment.
  Distraction? get distraction {
    final now = _distraction;
    if (now == null || now.opening != Opening.clear || _isSureOfTheWay) {
      return now;
    }
    return (of: now.of, opening: Opening.notYet);
  }

  bool get _isSureOfTheWay => _secondsDistracted >= _secondsToBeSureOfTheWay;

  void _followDistraction(double dt) {
    final before = _distraction;
    final now = _distraction = _distractionNow();
    _secondsDistracted = now == before ? _secondsDistracted + dt : 0;
    if (now == null) return;
    if (now.opening != Opening.notYet && !_isSureOfTheWay) return;
    _sayOnce(switch (now.opening) {
      Opening.clear => Aside.decoy,
      Opening.notYet => Aside.decoyComesPast,
      Opening.inTheWay => Aside.decoyInTheWay,
    });
  }

  Distraction? _distractionNow() {
    final distracted = hunters
        .where((hunter) => hunter.isDistracted)
        .fold<Hunter?>(
          null,
          (nearest, hunter) =>
              nearest == null || _distanceTo(hunter) < _distanceTo(nearest)
              ? hunter
              : nearest,
        );
    if (distracted == null) return null;
    return (of: distracted.profile, opening: _openingWith(distracted));
  }

  Opening _openingWith(Hunter distracted) {
    if (hunters.any(_isADangerNow)) return Opening.notYet;
    if (distracted.state != HunterState.searching) {
      return _isOnHisWay(distracted.position)
          ? Opening.inTheWay
          : Opening.clear;
    }
    if (_isOnHisWay(distracted.route.goal)) return Opening.inTheWay;
    final crossesIt = distracted.route
        .pathFrom(distracted.position, cells: _cellsOfTheWayWatched)
        .any(_isOnHisWay);
    return crossesIt ? Opening.notYet : Opening.clear;
  }

  bool _isOnHisWay(Vector2 place) {
    final goal = nextGoal;
    if (goal == null) return false;
    _wayOn.leadTo(goal);
    return _wayOn
        .from(player.position, cells: _cellsOfTheWayWatched)
        .any(
          (step) =>
              step.distanceTo(place) < _tooNearHisWay &&
              hasLineOfSight(grid, step, place),
        );
  }

  /// Where what he is after is, or the way out once he has it all.
  Cell? get nextGoal {
    if (isExitOpen) return _exit;
    final wanted = remainingErrands.first.item;
    final item = pickups.where((pickup) => pickup.type == wanted).firstOrNull;
    return item == null
        ? null
        : (x: item.position.x.floor(), y: item.position.y.floor());
  }

  /// Whether the player had better not move with him about: he looks this
  /// way, is on to the player already, or is about to come past him.
  bool _isADangerNow(Hunter hunter) {
    if (hunter.isHelpless || _distanceTo(hunter) > _recognisingRange) {
      return false;
    }
    if (hunter.isAlert && !hunter.isDistracted) return true;
    return _brain.isFacing(hunter, player.position) || _comesPast(hunter);
  }

  bool _comesPast(Hunter hunter) {
    if (hunter.state != HunterState.searching) return false;
    final way = hunter.route.goal - hunter.position;
    final toPlayer = player.position - hunter.position;
    final share = way.length2 == 0
        ? 0.0
        : (toPlayer.dot(way) / way.length2).clamp(0.0, 1.0);
    return (toPlayer - way * share).length < _tooNearHisWay;
  }

  /// How near the nearest of them is who has not found him, from 0 a few
  /// cells off to 1 on top of him.
  double get closeness {
    var nearest = _tooNearForComfort;
    for (final hunter in hunters) {
      if (hunter.isChasing || hunter.isHelpless || hunter.isFleeing) continue;
      nearest = math.min(nearest, _distanceTo(hunter));
    }
    return 1 - nearest / _tooNearForComfort;
  }

  /// Those whose steps he hears without having them in his view.
  Iterable<Hunter> get heardOnly => hunters.where(
    (hunter) =>
        hunter.hasMoved &&
        _isInEarshot(hunter) &&
        !_isInView(hunter, within: _halfTheScreen),
  );

  /// Whether his feet are heard by somebody just now.
  bool get isOverheard {
    final reach = footstepReach;
    return reach > 0 &&
        hunters.any(
          (hunter) =>
              !hunter.isStunned &&
              _distanceTo(hunter) <= reach * hunter.profile.hearing,
        );
  }

  /// How the chase that is on came about, for as long as it is news.
  Undoing? get freshUndoing =>
      elapsed - _undoneAt < _secondsOfAnUndoing ? undoing : null;

  /// How he has just got the better of somebody, for as long as it is news.
  Triumph? get freshTriumph =>
  /// The all clear would be a lie while somebody else is still about to come.
      elapsed - _triumphedAt < _secondsOfATriumph ? feats.latest : null;

  void _triumph(Feat feat, {HunterProfile? over}) {
    feats.add(feat, over: over);
    _triumphedAt = elapsed;
    if (feat == Feat.closeShave) {
      return _emit(GameEventType.closeShave, player.position);
    }
    _emit(GameEventType.outsmarted, player.position);
    if (awareness == Awareness.unnoticed) {
      _emit(GameEventType.allClear, player.position);
    }
  bool get _isSeen => awareness.index >= Awareness.spotted.index;

  }

    if (_isSeen) return feats.endTheRow();
  void _watchForFeats(double dt) {
    if (status != WorldStatus.running) return;
    for (final (:feat, :over) in feats.watch(hunters, player, grid, dt)) {
      _triumph(feat, over: over);
    }
  }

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
    closeShaves: closeShaves,
    feats: feats.inAll,
    mostFeatsInARow: feats.mostInARow,
    decoys: decoys,
    rivalsSentPacking: rivalsSentPacking,
    hasFoughtBack: hasFoughtBack,
    hasLeftByTheBackWay: hasLeftByTheBackWay,
  );

  Awareness get awareness {
    if (hunters.any((hunter) => hunter.isChasing)) return Awareness.chased;
    if (hunters.any(HunterBrain.hasSpottedPlayer)) return Awareness.spotted;
    final isSuspected = hunters.any(
      (hunter) =>
          hunter.suspicion > 0 || hunter.isAlert && !hunter.isDistracted,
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
    aimedThrow = intent.aim ? _aim() : null;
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
    _followDistraction(time);
    _watchForFeats(time);
    intent.clearOneShots();
  }

  void _tellChangesOfMind() {
    final wasPursued = _changesOfMind.isPursuitOn;
    final told = _events.length;
    _changesOfMind.tell(
      hunters,
      playerPosition: player.position,
      events: _events,
    );
    if (!wasPursued && _changesOfMind.isPursuitOn) chases++;
    if (wasPursued && !_changesOfMind.isPursuitOn) undoing = null;
    for (var event = told; event < _events.length; event++) {
      _takeNoteOf(_events[event]);
    }
    hunters.where((hunter) => hunter.hasJustMissedHim).forEach(_breatheAgain);
  }

  void _takeNoteOf(GameEvent change) {
    final hunter = _hunterCalled(change.hunter);
    if (hunter == null) return;
    switch (change.type) {
      case GameEventType.chaseBegan:
        undoing = _undoingBy(hunter);
        _undoneAt = elapsed;
      case GameEventType.heardSomething when change.isADecoyTaken:
        decoys++;
      case GameEventType.sawThroughIt:
        _sayOnce(Aside.sawThroughIt);
      case GameEventType.sentPacking:
        if (hunter.stateBefore.isAlert) {
          rivalsSentPacking++;
          _triumph(Feat.toldOn, over: hunter.profile);
        }
        if (_distanceTo(hunter) <= _recognisingRange) {
          _sayOnce(Aside.scolding);
        }
      case GameEventType.missedSomething when isAwareOf(hunter):
        _sayOnce(Aside.missed);
      case GameEventType.wentForHelp:
        _sayOnce(Aside.help);
      case _:
        break;
    }
  }

  Hunter? _hunterCalled(HunterProfile? profile) =>
      hunters.where((hunter) => hunter.profile == profile).firstOrNull;

  static Undoing _undoingBy(Hunter hunter) =>
      (by: hunter.profile, drawnBy: hunter.drawnBy, sureBy: hunter.sureBy);

  /// Counts a close shave, with a word from Rice where he has room for one.
  /// It waits until nobody is looking for him any longer.
  void _breatheAgain(Hunter hunter) {
    if (hunters.any((hunter) => hunter.isAlert)) return;
    hunter.hasJustMissedHim = false;
    closeShaves++;
    _triumph(Feat.closeShave, over: hunter.profile);
    if (message != null) return;
    _say(
      Message('Rice', sighsOfRelief[_random.nextInt(sighsOfRelief.length)]),
      seconds: _secondsOfARemark,
    );
  }

  void _sayOnce(Aside aside) {
    if (said.add(aside)) _say(aside.message, seconds: _secondsOfARemark);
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
    _makeNoise(
      player.position,
      footstepReach,
      player.isRunning ? NoiseKind.running : NoiseKind.steps,
    );
  }

  /// How many cells off his feet are heard just now.
  double get footstepReach =>
      player.loudness * haze.loudnessShare(underRoof: _isUnderRoof(player));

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
      speed: target.isSomebody
          ? ThrownBall.hardestThrow
          : ThrownBall.speedOfALob(
              target.position.distanceTo(player.position),
            ),
    );
  }

  AimedThrow? _aim() {
    if (player.balls == 0 || !_hasRoomToUseHisArms) return null;
    final ball = _flightFromHisHand();
    final path = <({double x, double y, double height})>[];
    Hunter? hits;
    for (var step = 0; step < _mostAimedSteps; step++) {
      final hasLanded = ball.update(_aimedStep, grid);
      path.add(
        (x: ball.position.x, y: ball.position.y, height: ball.height),
      );
      hits = _struckBy(ball);
      if (hasLanded || hits != null) break;
    }
    final heardBy = [
      for (final hunter in hunters)
        if (!identical(hunter, hits) &&
            !hunter.isStunned &&
            _hears(hunter, ball.position, _ballLoudness))
          hunter,
    ];
    return AimedThrow(
      path: path,
      landing: ball.position,
      hits: hits,
      heardBy: heardBy,
      bringsPast: _firstPastHim(heardBy, on: ball.position),
    );
  }

  Hunter? _firstPastHim(List<Hunter> walkers, {required Vector2 on}) {
    _wayToTheBall.leadTo((x: on.x.floor(), y: on.y.floor()));
    return walkers
        .where(
          (hunter) => _wayToTheBall
              .from(hunter.position, cells: _cellsOfTheWayWatched)
              .any(_isRightByHim),
        )
        .firstOrNull;
  }

  bool _isRightByHim(Vector2 place) =>
      place.distanceTo(player.position) < _tooNearForAThrow &&
      hasLineOfSight(grid, place, player.position);

  static bool _hears(Hunter hunter, Vector2 place, double loudness) =>
      hunter.position.distanceTo(place) <= loudness * hunter.profile.hearing;

  /// At his own feet, which whoever is after him comes to next.
  void _spillMarbles() {
    if (player.marbles == 0 || !_hasRoomToUseHisArms) return;
    player.marbles--;
    marbles.add(SpiltMarbles(player.position));
    _makeNoise(player.position.clone(), _marblesLoudness, NoiseKind.marbles);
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
    hasFoughtBack = true;
    _calls.add((
      position: hunter.position.clone(),
      loudness: _fallLoudness,
      kind: NoiseKind.fall,
      thrownFrom: null,
    ));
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
    hasFoughtBack = true;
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
        if (!player.isLow) {
          _makeNoise(_fixtures.facedCentre, _doorLoudness, NoiseKind.door);
        }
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

  int? _roundOf(HunterProfile profile) => _hunterCalled(profile)?.roundIndex;

  /// Brings everybody to where the player stood, and the water down on all
  /// of them.
  void _soundAlarm() {
    alarmsSounded++;
    haze.startSprinklers();
    _ringingAlarm = _fixtures.facedCentre;
    _nextRing = elapsed;
    _makeNoise(player.position.clone(), _alarmLoudness, NoiseKind.alarm);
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
      if (!isInTheBurst || hunter.isStunned) continue;
      _brain.stun(hunter);
      hasFoughtBack = true;
    }
    _makeNoise(place.clone(), _powderLoudness, NoiseKind.powder);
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
        _makeNoise(
          ball.position.clone(),
          _ballLoudness,
          NoiseKind.ball,
          thrownFrom: ball.thrownFrom,
        );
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
    final struck = _struckBy(ball);
    if (struck == null) return;
    ball.glanceOff(struck.position);
    if (struck.isStunned) return;
    _brain.stun(struck);
    hasFoughtBack = true;
    if (struck.profile.isStaff) teachersHit++;
    _makeNoise(
      struck.position,
      _ballLoudness,
      NoiseKind.ball,
      thrownFrom: ball.thrownFrom,
    );
    _emit(GameEventType.ballHit, struck.position);
    _say(_remarkOnHitting(struck.profile), seconds: _secondsOfARemark);
  }

  Hunter? _struckBy(ThrownBall ball) => hunters
      .where(
        (hunter) => ball.strikes(
          hunter.position,
          within: _ballReach,
          tall: Hunter.height,
        ),
      )
      .firstOrNull;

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
    _haveKeepersMissThings();
    _smallTalk.update(hunters, _brain, dt, tell: _overhear);
    _tellFootsteps();
  }

  void _overhear(GameEventType type, Hunter hunter) {
    _emit(type, hunter.position, hunter: hunter.profile);
    if (type == GameEventType.chatted && _isInView(hunter)) {
      _sayOnce(Aside.chatting);
    }
  }

  void _haveKeepersMissThings() => _notYetMissed.removeWhere((keeper, taken) {
    final hunter = _hunterCalled(keeper);
    final sees =
        hunter != null &&
        hunter.isAtLeisure &&
        elapsed - taken.since >= _secondsBeforeItIsMissed &&
        hunter.position.distanceTo(taken.place) < _missesFrom &&
        _brain.isFacing(hunter, taken.place);
    if (sees) _brain.missSomething(hunter);
    return sees;
  });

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

  bool _isInEarshot(Hunter hunter) => _distanceTo(hunter) <= hearingRange;

  double _distanceTo(Hunter hunter) =>
      hunter.position.distanceTo(player.position);

  /// Once for each search, however often he loses sight of the player.
  void _callOnFirstSight(Hunter hunter) {
    if (!hunter.isAlert) hunter.hasCalledTheOthers = false;
    if (hunter.hasCalledTheOthers) return;
    if (!HunterBrain.hasSpottedPlayer(hunter)) return;
    hunter.hasCalledTheOthers = true;
    _calls.add((
      position: player.position.clone(),
      loudness: _callLoudness,
      kind: NoiseKind.call,
      thrownFrom: null,
    ));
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
    if (level.keepers[item.type] case final keeper?) {
      _notYetMissed[keeper] = (place: item.position.clone(), since: elapsed);
    }
    if (awareness == Awareness.unnoticed) {
      final nose = Feats.noseOver(item.position, hunters, grid);
      _triumph(nose == null ? Feat.lifted : Feat.underHisNose, over: nose);
    }
    if (item.type == level.backWay?.opener) return _takeTheOpener();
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

  void _takeTheOpener() {
    hasTheOpener = true;
    _say(level.backWay!.reply, seconds: _secondsOnAir);
  }

  Set<PickupType> get _itemsHeld => {
    for (final errand in level.errands)
      if (!remainingErrands.contains(errand)) errand.item,
    if (hasTheOpener) level.backWay!.opener,
  };

  void _goOnFrom(Checkpoint from) {
    checkpoint = from;
    hasTheOpener = from.itemsHeld.contains(level.backWay?.opener);
    _hasSaidTheOpening = true;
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
    hunters.forEach(_putOnHisRound);
    eye.settle(player, grid);
  }

  /// Whoever had somewhere to be first has been there by now.
  static void _putOnHisRound(Hunter hunter) {
    if (hunter.firstStops.isEmpty || hunter.round.isEmpty) return;
    final (:x, :y) = hunter.round.first;
    hunter
      ..firstStops.clear()
      ..position = Vector2(x + 0.5, y + 0.5);
  }

  /// Whatever he has to say waits until nobody else is speaking.
  void _remarkOnWhatHeSees() {
    if (status != WorldStatus.running) return;
    if (message != null || player.isHiding) return;
    final stranger = hunters.where(_isSeenForTheFirstTime).firstOrNull;
    if (stranger == null) return _remarkOnTheRest();
    met.add(stranger.profile);
    _say(remarkOnSeeing(stranger.profile), seconds: _secondsOfARemark);
  }

  void _remarkOnTheRest() {
    if (_isUnderTheNoseOfOneWhoWillNotStoop) _sayOnce(Aside.underADesk);
    final opening = level.opening;
    final isDue = !_hasSaidTheOpening && elapsed >= _secondsBeforeTheOpening;
    if (opening == null || !isDue) return _remarkOnWhatHeHears();
    _hasSaidTheOpening = true;
    _say(opening, seconds: _secondsOnAir);
  }

  /// The staff are told from the rivals by their shoes, which Rice points
  /// out the first time that he hears either with nobody in sight.
  void _remarkOnWhatHeHears() {
    final walker = hunters.where(_isOnlyHeard).firstOrNull;
    if (walker == null) return;
    _sayOnce(walker.profile.isStaff ? Aside.hardShoes : Aside.trainers);
  }

  bool get _isUnderTheNoseOfOneWhoWillNotStoop =>
      player.isTuckedUnder &&
      hunters.any(
        (hunter) =>
            !hunter.profile.stoops &&
            hunter.isAlert &&
            _distanceTo(hunter) <= _armsLength * 2,
      );

  bool _isOnlyHeard(Hunter hunter) =>
      hunter.hasMoved &&
      !met.contains(hunter.profile) &&
      !hunter.state.isEngaged &&
      _isInEarshot(hunter) &&
      !hasLineOfSight(grid, player.position, hunter.position);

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
    } else if (isOpen(grid.tileAt(x, y))) {
      hasLeftByTheBackWay = grid.tileAt(x, y) == TileType.sideGate;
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
    final catcher = _hunterCalled(by);
    undoing = catcher == null ? null : _undoingBy(catcher);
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
    feats.endTheRow();
      ..standAt(Vector2(x + 0.5, y + 0.5))
      ..pitch = 0;
    eye.settle(player, grid);
    for (final hunter in hunters) {
      _brain.sendBack(hunter);
    }
    _changesOfMind.forget(hunters);
    undoing = null;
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

  void _makeNoise(
    Vector2 position,
    double loudness,
    NoiseKind kind, {
    Vector2? thrownFrom,
  }) {
    if (loudness <= 0) return;
    _noises.add((
      position: position,
      loudness: loudness,
      kind: kind,
      thrownFrom: thrownFrom,
    ));
    if (kind != NoiseKind.steps && kind != NoiseKind.running) {
      _emit(GameEventType.noiseMade, position, weight: loudness);
    }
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
