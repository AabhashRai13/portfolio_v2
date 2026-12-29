import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

enum HunterState {
  waiting,
  patrolling,
  searching,
  lookingAround,
  chasing,

  /// On his way to a hiding place, and then at the door of it.
  checking,
  listening,

  /// A teacher giving one of the rivals a piece of his mind.
  scolding,

  /// Passing the time of day with one of his own.
  chatting,

  /// Running off, from a teacher or to fetch somebody.
  fleeing,
  stunned;

  bool get isChase => this == chasing;

  bool get isAlert => switch (this) {
    searching || lookingAround || chasing || checking || listening => true,
    waiting ||
    patrolling ||
    scolding ||
    chatting ||
    fleeing ||
    stunned => false,
  };

  /// A hunter who sees stars is still to be reckoned with.
  bool get isEngaged => isAlert || this == stunned;
}

class Hunter {
  Hunter({
    required this.profile,
    required this.position,
    required LevelGrid grid,
    this.round = const [],
    this.roundIndex,
    List<Cell> firstStops = const [],
  }) : home = position.clone(),
       firstStops = [...firstStops],
       route = FlowField(grid, passesDoors: true),
       beat = _cellsAround(position, grid, profile.patrolRange);

  static const double radius = 0.2;
  static const double height = 0.8;

  /// Cells walked per step.
  static const double stride = 0.6;

  /// Cells between the steps that are heard: one foot's, since both make a
  /// patter at a run.
  static const double heardStride = stride * 2;
  static const int _shortestWalk = 3;

  final HunterProfile profile;

  /// Where he started the day.
  final Vector2 home;

  /// Leads to wherever he is going.
  final FlowField route;

  /// The cells he patrols if he has no [round].
  final List<(int, int)> beat;

  final Round round;

  /// Which of the level's rounds for him his [round] is, if it has any.
  final int? roundIndex;

  /// Where he goes once, before he takes up his [round].
  final List<Cell> firstStops;

  /// The index in [round] of where he goes next.
  int nextStop = 0;

  /// Whether something has taken him away from his [round].
  bool isOffRound = false;

  Vector2 position;
  double facing = 0;
  HunterState state = HunterState.waiting;
  double stateTime = 0;
  double restSeconds = 1;
  double walked = 0;

  /// How sure he is that he sees somebody, from 0 to 1.
  double suspicion = 0;
  bool seesPlayer = false;
  bool sawPlayerHide = false;
  bool hasCalledTheOthers = false;

  /// Since he last became alert. One who only heard something has not.
  bool hasMadeOutPlayer = false;

  /// The most that his [suspicion] has come to since it was last nothing.
  double peakSuspicion = 0;

  /// What first brought him over, and what then left him in no doubt, since
  /// he was last at his ease.
  Giveaway? drawnBy;
  Giveaway? sureBy;

  /// The hiding place that he means to look into, and how many he has
  /// looked into since he last became alert.
  Cell? placeToCheck;
  int placesChecked = 0;

  /// Where a noise came from that he only turns to look at.
  Vector2? watchedPlace;

  /// The ball that he has gone to look at, if that is what he is about.
  ThrownBall? ballInMind;

  /// How many he has gone to look at, and the last of them.
  int ballsFollowed = 0;
  ThrownBall? lastBallFollowed;

  /// Whether he has just worked out that somebody threw it, which has yet to
  /// be told.
  bool hasSeenThroughIt = false;

  /// Where he last knew the player to be.
  Vector2? lastSawPlayerAt;

  /// Whom he is running to fetch, or giving a piece of his mind.
  Hunter? helper;
  Hunter? scolded;

  /// Whom he has stopped to talk to.
  Hunter? companion;

  /// Seconds since he last gave up looking for a player whom he had seen.
  double secondsSinceLost = double.infinity;

  /// Seconds before he can lay hands on a player whom he has only just
  /// walked into or made out, or begin to strike him.
  double startledLeft = 0;

  /// Whether he has found something of his gone, and keeps his eyes open.
  bool isWary = false;

  /// Whether he came close to finding the player and missed him, which has
  /// yet to be counted.
  bool hasJustMissedHim = false;

  /// Seconds since a teacher last sent him packing.
  double secondsSinceScolded = double.infinity;

  /// Seconds for which he has heard somebody breathe in it.
  double breathHeard = 0;

  /// Seconds until the blow that he has begun lands, if he has begun one.
  double? windUp;

  /// Seconds before he can begin another.
  double restLeft = 0;

  /// Seconds for which a shove still has him staggering.
  double reelingLeft = 0;

  /// As they were when he was last told to [remember].
  HunterState stateBefore = HunterState.waiting;
  double walkedBefore = 0;

  bool get isAlert => state.isAlert;

  /// Gone to see about a ball, with no idea who threw it.
  bool get isDistracted =>
      isAlert &&
      !isChasing &&
      !seesPlayer &&
      !hasMadeOutPlayer &&
      (drawnBy?.isADecoy ?? false);

  bool get isChasing => state.isChase;

  bool get isFleeing => state == HunterState.fleeing;

  /// After the player or away from somebody.
  bool get isRunning => isChasing || isFleeing;

  /// Free to pass the time of day.
  bool get isAtLeisure =>
      state == HunterState.waiting || state == HunterState.patrolling;

  bool get isStartled => startledLeft > 0;

  /// Whether another ball would be one too many for him to believe in.
  bool get isWiseToBalls => ballsFollowed >= profile.ballsBelieved;

  bool get isStunned => state == HunterState.stunned;

  bool get isReeling => reelingLeft > 0;

  /// Seeing stars or staggering, he can do nothing to anybody.
  bool get isHelpless => isStunned || isReeling;

  /// Whoever shoots stands still to do it.
  bool get isTakingAim => windUp != null && (profile.weapon?.shoots ?? false);

  bool get isWalking =>
      state == HunterState.patrolling ||
      state == HunterState.searching ||
      state == HunterState.checking ||
      isRunning;

  bool get hasMoved => walked > walkedBefore;

  bool get hasTakenAStep => walked ~/ heardStride > walkedBefore ~/ heardStride;

  void remember() {
    stateBefore = state;
    walkedBefore = walked;
  }

  void enter(HunterState next) {
    state = next;
    stateTime = 0;
    if (state.isEngaged) isOffRound = true;
  }

  void turnTowards(double heading, {required double atMost}) {
    final turn = (heading - facing + math.pi) % (2 * math.pi) - math.pi;
    facing += turn.clamp(-atMost, atMost);
  }

  static List<(int, int)> _cellsAround(
    Vector2 home,
    LevelGrid grid,
    int longestWalk,
  ) {
    final fromHome = FlowField(grid, passesDoors: true)
      ..rebuild(home.x.floor(), home.y.floor());
    return [
      for (var y = 0; y < grid.height; y++)
        for (var x = 0; x < grid.width; x++)
          if (fromHome.distanceAt(x, y) case final walk
              when walk >= _shortestWalk && walk <= longestWalk)
            if (grid.doorAt(x, y) == null) (x, y),
    ];
  }
}
