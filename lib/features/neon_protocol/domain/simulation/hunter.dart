import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

enum HunterState {
  waiting,
  patrolling,
  searching,
  lookingAround,
  chasing,
  stunned,
}

class Hunter {
  Hunter({
    required this.profile,
    required this.position,
    required LevelGrid grid,
  }) : home = position.clone(),
       route = FlowField(grid, passesDoors: true),
       beat = _cellsAround(position, grid, profile.patrolRange);

  static const double radius = 0.2;
  static const double height = 0.8;

  /// Cells walked per step.
  static const double stride = 0.6;
  static const int _shortestWalk = 3;

  final HunterProfile profile;

  /// Where he started the day.
  final Vector2 home;

  /// Leads to wherever he is going.
  final FlowField route;

  /// The cells he patrols.
  final List<(int, int)> beat;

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

  /// Seconds until the blow that he has begun lands, if he has begun one.
  double? windUp;

  /// Seconds before he can begin another.
  double restLeft = 0;

  bool get isAlert =>
      state == HunterState.searching ||
      state == HunterState.lookingAround ||
      isChasing;

  bool get isChasing => state == HunterState.chasing;

  bool get isStunned => state == HunterState.stunned;

  /// Whoever shoots stands still to do it.
  bool get isTakingAim => windUp != null && (profile.weapon?.shoots ?? false);

  bool get isWalking =>
      state == HunterState.patrolling ||
      state == HunterState.searching ||
      isChasing;

  void enter(HunterState next) {
    state = next;
    stateTime = 0;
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
