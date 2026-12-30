import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/aimed_throw.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/cover.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

/// A ball is heard where it lands, which is not where it was thrown from.
typedef Noise = ({
  Vector2 position,
  double loudness,
  NoiseKind kind,
  ThrownBall? ball,
});

/// Moves the hunters around the school and decides what they notice.
class HunterBrain {
  HunterBrain(this._grid, this._random, this._haze, this._cover);

  static const double _touchRange = 0.6;

  /// Suspicion at which a hunter comes over to look.
  static const double curiosity = 0.4;
  static const double _secondsToRecogniseNearby = 0.9;
  static const double _extraSecondsPerCell = 0.25;
  static const double _calmPerSecond = 0.2;
  static const double stunSeconds = 4;

  /// How much of his usual notice a teacher has to spare for the player
  /// while he is busy with somebody else.
  static const double _noticeWhileScolding = 0.35;
  static const double scoldSeconds = 3;

  /// And how much one has who has a ball to look at. He looks no further to
  /// either side of it than this, in radians.
  static const double _noticeWhileDistracted = 0.5;
  static const double _noticeWhileChatting = 0.6;
  static const double _noticeOnceWary = 1.25;
  static const double chatSeconds = 6;

  /// How long he takes to believe it when he walks right into the player,
  /// and when he makes him out from further off.
  static const double _secondsStartledByABump = 0.9;
  static const double _secondsStartledBySight = 0.35;
  static const double _hearingWhileDistracted = 0.4;
  static const double _looksAsideFromABall = 0.5;
  static const double _looksAsideAt = 1.2;
  static const double _secondsBeforeHeDaresComeBack = 30;

  /// How long a rival who has been sent packing keeps out of the way, at
  /// the least.
  static const double _secondsOutOfTheWay = 4;

  /// A rival with another of his own this near does not go for help.
  static const double _company = 6;
  static const double _nearEnoughToTell = 2;
  static const double _longestHeLooksForHelp = 25;

  /// How near a noise has to be for one who watches from afar to walk over.
  static const double _worthWalkingOverTo = 4;

  /// How sure he must have been for his giving up to count as a close shave.
  static const double _nearlySure = 0.25;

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
    hunter
      ..stateTime += dt
      ..startledLeft = math.max(0, hunter.startledLeft - dt)
      ..secondsSinceScolded += dt;
    if (hunter.isStunned) return _comeRound(hunter);
    if (hunter.isReeling) return _findHisFeet(hunter, others, dt);
    if (hunter.isFleeing) {
      _runOff(hunter, dt);
      return _keepClearOf(others, hunter);
    }
    _look(hunter, player, dt);
    if (_touches(hunter, player)) _walkInto(hunter, player);
    if (!hunter.seesPlayer) _listen(hunter, noises);
    if (hunter.profile.scoldsTrespassers) _watchForTrespassers(hunter, others);
    _act(hunter, player, dt);
    _keepClearOf(others, hunter);
  }

  void noticeHiding(Hunter hunter, Player player) {
    hunter.sawPlayerHide = hasSpottedPlayer(hunter);
    if (!hunter.sawPlayerHide) return;
    hunter.sureBy = Giveaway.sawHimHide;
    _search(hunter, player.hidingEntrance!);
  }

  /// Whether he would see somebody who stood at [place], if he looked that
  /// way.
  bool couldSeePlace(Hunter hunter, Vector2 place) =>
      !hunter.isStunned &&
      _isInSightRange(hunter, place - hunter.position) &&
      hasLineOfSight(_grid, hunter.position, place);

  /// Whether he looks towards [place] with nothing in between.
  bool isFacing(Hunter hunter, Vector2 place) =>
      couldSeePlace(hunter, place) &&
      _isInSightCone(hunter, place - hunter.position);

  /// Whether he would see the player if he looked his way.
  bool couldSee(Hunter hunter, Player player) =>
      !hunter.isStunned &&
      _isInSightRange(hunter, player.position - hunter.position) &&
      _plainnessOf(player, to: hunter) > 0;

  void _walkInto(Hunter hunter, Player player) {
    if (!hunter.isChasing) hunter.startledLeft = _secondsStartledByABump;
    setOn(hunter, player, by: Giveaway.metHim);
  }

  /// Being sure of the player is not enough: he has to get hold of him.
  bool catches(Hunter hunter, Player player) {
    if (hunter.isHelpless || hunter.isStartled) return false;
    if (player.hidingEntrance case final entrance?) {
      return hunter.profile.fetchesFromHiding &&
          hunter.sawPlayerHide &&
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

  /// Leaves him in no doubt of the player, whom he goes straight for. One
  /// who was not after him already has learned of him [by] this.
  void setOn(Hunter hunter, Player player, {Giveaway? by}) {
    if (!hunter.isChasing) hunter.sureBy = by ?? hunter.sureBy;
    hunter
      ..seesPlayer = true
      ..suspicion = 1
      ..lastSawPlayerAt = player.position.clone();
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
      ..hasJustMissedHim = false
      ..peakSuspicion = 0
      ..isOffRound = true
      ..windUp = null
      ..reelingLeft = 0;
    _putAtEase(hunter);
    if (!hunter.isStunned) _rest(hunter);
  }

  /// Knocks everything he knew out of his head for a while.
  void stun(Hunter hunter) {
    hunter
      ..suspicion = 0
      ..seesPlayer = false
      ..sawPlayerHide = false
      ..hasMadeOutPlayer = false
      ..peakSuspicion = 0
      ..reelingLeft = 0;
    _putAtEase(hunter);
    hunter.enter(HunterState.stunned);
  }

  void _putAtEase(Hunter hunter) => hunter
    ..drawnBy = null
    ..sureBy = null
    ..placesChecked = 0
    ..placeToCheck = null
    ..watchedPlace = null
    ..ballInMind = null
    ..helper = null
    ..scolded = null
    ..companion = null;

  /// Sends him staggering back from the player, and leaves him in no doubt
  /// of who did it.
  void shoveBack(Hunter hunter, Player player) {
    setOn(hunter, player, by: Giveaway.wasShoved);
    final away = hunter.position - player.position;
    final direction = away.length2 == 0
        ? Vector2(math.cos(player.angle), math.sin(player.angle))
        : away.normalized();
    _move(hunter, direction * math.max(0, _shovedOutTo - away.length));
    hunter
      ..windUp = null
      ..lastSawPlayerAt = player.position.clone()
      ..reelingLeft = hunter.profile.reelSeconds;
  }

  void _findHisFeet(Hunter hunter, List<Hunter> others, double dt) {
    hunter.reelingLeft = math.max(0, hunter.reelingLeft - dt);
    if (hunter.isReeling || !hunter.profile.needsCompany) return;
    final helper = _nearestOfHisOwn(hunter, others);
    if (helper == null || _isNear(hunter, helper, within: _company)) return;
    _runFor(hunter, helper);
  }

  static Hunter? _nearestOfHisOwn(Hunter hunter, List<Hunter> others) {
    Hunter? nearest;
    for (final other in others) {
      if (identical(other, hunter) || other.profile.isStaff) continue;
      if (other.isStunned || other.isFleeing) continue;
      final isNearer =
          nearest == null ||
          _gapBetween(hunter, other) < _gapBetween(hunter, nearest);
      if (isNearer) nearest = other;
    }
    return nearest;
  }

  static double _gapBetween(Hunter one, Hunter other) =>
      one.position.distanceTo(other.position);

  static bool _isNear(Hunter one, Hunter other, {required double within}) =>
      _gapBetween(one, other) <= within;

  void _runFor(Hunter hunter, Hunter helper) {
    _forgetThePlayer(hunter);
    hunter
      ..helper = helper
      ..enter(HunterState.fleeing);
  }

  void _forgetThePlayer(Hunter hunter) => hunter
    ..suspicion = 0
    ..peakSuspicion = 0
    ..seesPlayer = false
    ..sawPlayerHide = false
    ..hasMadeOutPlayer = false
    ..windUp = null;

  /// To whoever he means to fetch, or back to where his round starts.
  void _runOff(Hunter hunter, double dt) {
    final helper = hunter.helper;
    if (helper == null) {
      _follow(hunter, hunter.profile.chaseSpeed, dt);
      final hasGotAway =
          _hasReachedGoal(hunter) && hunter.stateTime >= _secondsOutOfTheWay;
      if (hasGotAway) _rest(hunter);
      return;
    }
    _headFor(hunter, helper.position);
    _follow(hunter, hunter.profile.chaseSpeed, dt);
    if (hunter.stateTime > _longestHeLooksForHelp) return _startPatrol(hunter);
    final hasFoundHim =
        _isNear(hunter, helper, within: _nearEnoughToTell) &&
        hasLineOfSight(_grid, hunter.position, helper.position);
    if (hasFoundHim) _bringBack(hunter, helper);
  }

  void _bringBack(Hunter hunter, Hunter helper) {
    final place = hunter.lastSawPlayerAt ?? hunter.position;
    for (final one in [hunter, if (!helper.isHelpless) helper]) {
      if (one.isChasing) continue;
      one.drawnBy ??= Giveaway.wasCalled;
      _search(one, place);
    }
    hunter.helper = null;
  }

  void _watchForTrespassers(Hunter teacher, List<Hunter> others) {
    if (teacher.isChasing || teacher.state == HunterState.scolding) return;
    for (final other in others) {
      if (_isTrespassing(other) && _seesHunter(teacher, other)) {
        return _scold(teacher, other);
      }
    }
  }

  static bool _isTrespassing(Hunter hunter) =>
      !hunter.profile.isStaff &&
      !hunter.isFleeing &&
      !hunter.isStunned &&
      hunter.secondsSinceScolded > _secondsBeforeHeDaresComeBack;

  bool _seesHunter(Hunter hunter, Hunter other) {
    final toOther = other.position - hunter.position;
    return _isInSightRange(hunter, toOther) &&
        _isInSightCone(hunter, toOther) &&
        !_haze.hides(hunter.position, other.position) &&
        hasLineOfSight(_grid, hunter.position, other.position);
  }

  /// The rival puts the player out of the teacher's head.
  void _scold(Hunter teacher, Hunter rival) {
    teacher
      ..sawPlayerHide = false
      ..hasMadeOutPlayer = false
      ..scolded = rival
      ..enter(HunterState.scolding);
    _forgetThePlayer(rival);
    final (:x, :y) = _furthestOfHisStops(rival, from: teacher);
    rival
      ..helper = null
      ..isOffRound = true
      ..reelingLeft = 0
      ..secondsSinceScolded = 0
      ..route.rebuild(x, y)
      ..enter(HunterState.fleeing);
  }

  /// Of his round, or where he started the day if he has none.
  static Cell _furthestOfHisStops(Hunter rival, {required Hunter from}) {
    final home = (x: rival.home.x.floor(), y: rival.home.y.floor());
    double gapTo(Cell stop) => from.position.distanceToSquared(_centreOf(stop));
    return rival.round.fold(
      home,
      (furthest, stop) => gapTo(stop) > gapTo(furthest) ? stop : furthest,
    );
  }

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
      if (hunter.suspicion == 0 && !hunter.isAlert) _thinkNoMoreOfIt(hunter);
      return;
    }
    final seconds =
        _secondsToRecogniseNearby + toPlayer.length * _extraSecondsPerCell;
    hunter.suspicion = math.min(
      1,
      hunter.suspicion +
          dt *
              _noticeOf(hunter) *
              player.pace.visibility *
              visibility /
              seconds,
    );
    hunter.peakSuspicion = math.max(hunter.peakSuspicion, hunter.suspicion);
    if (hunter.suspicion >= 1) {
      if (!hunter.isChasing) {
        hunter
          ..sureBy = _sightOf(player, by: hunter)
          ..startledLeft = _secondsStartledBySight;
      }
      return _chase(hunter, player.position);
    }
    if (hunter.suspicion < curiosity) return;
    hunter.lastSawPlayerAt = player.position.clone();
    hunter.drawnBy ??= _sightOf(player, by: hunter);
    _search(hunter, player.position);
  }

  /// A glimpse that never brought him over is a close shave all the same.
  static void _thinkNoMoreOfIt(Hunter hunter) {
    hunter.hasJustMissedHim |= hunter.peakSuspicion >= _nearlySure;
    hunter.peakSuspicion = 0;
  }

  static double _noticeOf(Hunter hunter) =>
      hunter.profile.watchfulness *
      switch (hunter.state) {
        HunterState.scolding => _noticeWhileScolding,
        HunterState.chatting => _noticeWhileChatting,
        _ when hunter.ballInMind != null && !hunter.hasMadeOutPlayer =>
          _noticeWhileDistracted,
        _ when hunter.isWary => _noticeOnceWary,
        _ => 1,
      };

  Giveaway _sightOf(Player player, {required Hunter by}) {
    if (player.isTuckedUnder) return Giveaway.sawHimUnderADesk;
    if (!_seesPart(by, player, player.position)) return Giveaway.sawHisHead;
    if (player.isLow) return Giveaway.sawHimKeepingLow;
    return player.isRunning ? Giveaway.sawHimRunning : Giveaway.sawHimInTheOpen;
  }

  /// How plainly he sees the player, where 1 is standing in the open and 0 is
  /// not at all.
  double _visibilityTo(Hunter hunter, Player player, Vector2 toPlayer) {
    final looksHisWay =
        _isInSightRange(hunter, toPlayer) && _isInSightCone(hunter, toPlayer);
    return looksHisWay ? _plainnessOf(player, to: hunter) : 0;
  }

  /// How plainly the player is to be seen from where a hunter stands,
  /// whichever way he looks.
  double _plainnessOf(Player player, {required Hunter to}) {
    if (player.isHiding) return 0;
    if (_haze.hides(to.position, player.position)) return 0;
    if (player.isTuckedUnder) {
      return _bendsDownTo(to, player) ? _visibilityUnderFurniture : 0;
    }
    if (_seesPart(to, player, player.position)) {
      return _cover.visibilityShare(player);
    }
    final head = player.headRoundCorner;
    final isHeadSeen = head != null && _seesPart(to, player, head);
    return isHeadSeen ? _visibilityOfAHead : 0;
  }

  bool _isInSightRange(Hunter hunter, Vector2 toWhat) =>
      toWhat.length <= _sightRangeOf(hunter);

  static bool _isInSightCone(Hunter hunter, Vector2 toWhat) {
    final ahead = Vector2(math.cos(hunter.facing), math.sin(hunter.facing));
    final cosHalfSightCone = math.cos(hunter.profile.sightHalfAngle);
    return ahead.dot(toWhat) >= toWhat.length * cosHalfSightCone;
  }

  bool _seesPart(Hunter hunter, Player player, Vector2 part) =>
      hasLineOfSight(_grid, hunter.position, part) &&
      !_cover.hides(player, hunter.position, at: part);

  bool _bendsDownTo(Hunter hunter, Player player) =>
      hunter.profile.stoops &&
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
    if (latest == null) return;
    if (hunter.hasMadeOutPlayer) {
      hunter.drawnBy ??= Giveaway.heard(latest.kind);
    } else {
      _wonderAbout(latest, hunter);
    }
    if (_onlyWatches(hunter, latest.position)) {
      return _watch(hunter, latest.position);
    }
    _search(hunter, latest.position);
  }

  /// What he would do about a ball that came down at [place], and nothing if
  /// he would not hear it.
  BallAnswer? answerToABall(
    Hunter hunter, {
    required Vector2 place,
    required double loudness,
  }) {
    final isDeafToIt =
        hunter.isHelpless ||
        hunter.isFleeing ||
        hunter.position.distanceTo(place) > loudness * hunter.profile.hearing;
    if (isDeafToIt) return null;
    if (hunter.seesPlayer) return BallAnswer.keepsHisEyesOnThePlayer;
    if (_onlyWatches(hunter, place)) return BallAnswer.onlyLooks;
    return hunter.isWiseToBalls && !hunter.hasMadeOutPlayer
        ? BallAnswer.comesForTheThrower
        : BallAnswer.goesToLook;
  }

  /// The bounces of one ball are all one ball to him, whatever else he hears
  /// in between.
  static void _wonderAbout(Noise noise, Hunter hunter) {
    hunter
      ..drawnBy = Giveaway.heard(noise.kind)
      ..ballInMind = noise.ball;
    final ball = noise.ball;
    if (ball == null || identical(ball, hunter.lastBallFollowed)) return;
    hunter
      ..lastBallFollowed = ball
      ..ballsFollowed += 1;
  }

  static bool _onlyWatches(Hunter hunter, Vector2 noise) =>
      hunter.profile.watchesFromAfar &&
      !hunter.isChasing &&
      hunter.state != HunterState.searching &&
      hunter.position.distanceTo(noise) > _worthWalkingOverTo;

  /// Turns to where the noise was and stays where he is.
  void _watch(Hunter hunter, Vector2 place) {
    hunter.watchedPlace = place.clone();
    if (hunter.state == HunterState.lookingAround) {
      hunter.stateTime = 0;
    } else {
      hunter.enter(HunterState.lookingAround);
    }
  }

  static bool _reaches(Noise noise, Hunter hunter) {
    final isLostOnHim = hunter.isDistracted && noise.kind == NoiseKind.steps;
    return hunter.position.distanceTo(noise.position) <=
        noise.loudness *
            hunter.profile.hearing *
            (isLostOnHim ? _hearingWhileDistracted : 1);
  }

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
        if (_hasReachedGoal(hunter)) _lookIntoIt(hunter);
      case HunterState.chasing when hunter.isStartled || hunter.isTakingAim:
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
        _lookAbout(hunter, dt);
        if (hunter.stateTime >= hunter.profile.lookAroundSeconds) {
          _leaveOff(hunter);
        }
      case HunterState.checking:
        _follow(hunter, hunter.profile.strollSpeed, dt);
        if (_hasReachedGoal(hunter)) _startListening(hunter);
      case HunterState.listening:
        _listenAtTheDoor(hunter, player, dt);
      case HunterState.scolding:
        _faceTheOther(hunter, hunter.scolded, dt);
        if (hunter.stateTime >= scoldSeconds) _startPatrol(hunter);
      case HunterState.chatting:
        _faceTheOther(hunter, hunter.companion, dt);
        if (hunter.stateTime >= chatSeconds) _startPatrol(hunter);
      case HunterState.fleeing:
        break;
    }
  }

  /// One who has been sent after too many balls goes to see who throws them.
  void _lookIntoIt(Hunter hunter) {
    final ball = hunter.ballInMind;
    final seesThroughIt =
        ball != null && hunter.ballsFollowed > hunter.profile.ballsBelieved;
    if (!seesThroughIt) return hunter.enter(HunterState.lookingAround);
    hunter
      ..ballInMind = null
      ..drawnBy = Giveaway.sawThroughIt
      ..hasSeenThroughIt = true;
    _headFor(hunter, ball.thrownFrom);
  }

  /// All round him where he lost the player, about the ball that he came to
  /// see, or towards a noise that he only watches.
  void _lookAbout(Hunter hunter, double dt) {
    final watched = hunter.watchedPlace;
    if (watched == null && hunter.isDistracted) {
      hunter.facing +=
          math.cos(hunter.stateTime * _looksAsideAt) *
          _looksAsideFromABall *
          _looksAsideAt *
          dt;
      return;
    }
    if (watched == null) {
      hunter.facing += math.sin(hunter.stateTime * 1.6) * 1.9 * dt;
      return;
    }
    _turnTo(hunter, watched, dt);
  }

  void _faceTheOther(Hunter hunter, Hunter? other, double dt) {
    if (other != null) _turnTo(hunter, other.position, dt);
  }

  /// Both stand and face each other for a while.
  void stopToChat(Hunter one, Hunter other) {
    for (final (hunter, companion) in [(one, other), (other, one)]) {
      hunter
        ..companion = companion
        ..isOffRound = true
        ..enter(HunterState.chatting);
    }
  }

  /// Sends both to where [teller] lost the player.
  void takeTheWordOf(Hunter teller, Hunter listener) {
    final place = teller.lastSawPlayerAt;
    if (place == null) return;
    teller.secondsSinceLost = double.infinity;
    listener.drawnBy = Giveaway.wasCalled;
    _search(listener, place);
  }

  /// Leaves him wary for the rest of the day, and has him look about.
  void missSomething(Hunter hunter) {
    hunter
      ..isWary = true
      ..drawnBy = Giveaway.missedSomething
      ..enter(HunterState.lookingAround);
  }

  void _turnTo(Hunter hunter, Vector2 place, double dt) {
    final toPlace = place - hunter.position;
    hunter.turnTowards(
      math.atan2(toPlace.y, toPlace.x),
      atMost: hunter.profile.turnPerSecond * dt,
    );
  }

  /// One who knows that the player is about looks into the hiding places
  /// near him, as many as he has the patience for, before he goes back to
  /// his day.
  void _leaveOff(Hunter hunter) {
    final place = _mayCheckAnother(hunter)
        ? _nearestHidingPlace(hunter, except: hunter.placeToCheck)
        : null;
    if (place == null) return _startPatrol(hunter);
    hunter
      ..placeToCheck = place
      ..placesChecked += 1
      ..watchedPlace = null
      ..route.rebuild(place.x, place.y)
      ..enter(HunterState.checking);
  }

  static bool _mayCheckAnother(Hunter hunter) =>
      hunter.placesChecked < hunter.profile.hidingPlacesChecked &&
      (hunter.hasMadeOutPlayer ||
          hunter.profile.checksOnAHunch ||
          hunter.drawnBy == Giveaway.missedSomething);

  Cell? _nearestHidingPlace(Hunter hunter, {Cell? except}) {
    final (x, y) = (hunter.position.x.floor(), hunter.position.y.floor());
    final walk = FlowField(_grid)..rebuild(x, y);
    Cell? nearest;
    var fewestSteps = _furthestPlaceToCheck + 1;
    for (var placeY = y - fewestSteps; placeY <= y + fewestSteps; placeY++) {
      for (var placeX = x - fewestSteps; placeX <= x + fewestSteps; placeX++) {
        if (!_grid.tileAt(placeX, placeY).isHidingPlace) continue;
        if ((x: placeX, y: placeY) == except) continue;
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
    _turnTo(hunter, _centreOf(hunter.placeToCheck!), dt);
    final isAtHisDoor = player.isHiding && _isListeningAt(hunter, player);
    if (isAtHisDoor && !player.isHoldingBreath) hunter.breathHeard += dt;
    if (hunter.breathHeard >= _breathThatGivesAway) {
      hunter
        ..sawPlayerHide = true
        ..sureBy = Giveaway.heardHimBreathe;
    } else if (hunter.stateTime >= hunter.profile.listenSeconds) {
      hunter.hasJustMissedHim |= isAtHisDoor;
      _leaveOff(hunter);
    }
  }

  void _sway(Hunter hunter, double dt) {
    final HunterProfile(:scanSpeed, :scanArc) = hunter.profile;
    hunter.facing +=
        math.cos(hunter.stateTime * scanSpeed) * scanArc * scanSpeed * dt;
  }

  void _rest(Hunter hunter) {
    final HunterProfile(:shortestRest, :longestRest) = hunter.profile;
    hunter
      ..restSeconds =
          shortestRest + _random.nextDouble() * (longestRest - shortestRest)
      ..enter(HunterState.waiting);
  }

  /// Back to his day, with whatever he was after put out of his mind.
  void _startPatrol(Hunter hunter) {
    if (hunter.isAlert) _giveHimUp(hunter);
    _putAtEase(hunter);
    final goal = _nextStopOf(hunter);
    if (goal == null) return _rest(hunter);
    hunter
      ..route.rebuild(goal.x, goal.y)
      ..enter(HunterState.patrolling);
  }

  /// A search that never became a chase is a close shave, if he had seen
  /// anything of the player at all.
  static void _giveHimUp(Hunter hunter) {
    if (hunter.hasMadeOutPlayer) hunter.secondsSinceLost = 0;
    final wasNearlySure =
        hunter.sureBy == null && hunter.peakSuspicion >= _nearlySure;
    hunter
      ..hasJustMissedHim |= wasNearlySure
      ..peakSuspicion = 0;
  }

  Cell? _nextStopOf(Hunter hunter) {
    if (hunter.firstStops.isNotEmpty) return hunter.firstStops.removeAt(0);
    return hunter.round.isEmpty ? _anyOfHisBeat(hunter) : _takeNextStop(hunter);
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

  void _facePlayer(Hunter hunter, Player player, double dt) =>
      _turnTo(hunter, player.position, dt);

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
    if (toPlayer.length < hunter.profile.keepsBack) return;
    _walk(hunter, toPlayer.normalized(), hunter.profile.chaseSpeed, dt);
  }

  void _follow(Hunter hunter, double speed, double dt, {bool turns = true}) {
    final direction = hunter.route.directionFrom(hunter.position);
    if (direction == null || _hasReachedGoal(hunter)) return;
    if (turns) {
      hunter.turnTowards(
        math.atan2(direction.y, direction.x),
        atMost: hunter.profile.turnPerSecond * dt,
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
