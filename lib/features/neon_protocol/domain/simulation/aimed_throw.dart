import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

/// What somebody does about a ball that he hears come down.
enum BallAnswer {
  goesToLook,

  /// Turns to it and stays where he is.
  onlyLooks,

  /// Knows what it is for, and goes to see who threw it.
  comesForTheThrower,

  /// Has the player in his sight, and cares for nothing else.
  keepsHisEyesOnThePlayer,
}

/// The way of a ball that has yet to be thrown.
class AimedFlight {
  AimedFlight._({
    required this.path,
    required this.landing,
    required this.lastHeardAt,
    required this.hits,
  });

  factory AimedFlight.of(
    ThrownBall ball,
    LevelGrid grid, {
    required Hunter? Function(ThrownBall ball) struckBy,
  }) {
    final path = <AimedPoint>[];
    Vector2? landing;
    Vector2? lastHeardAt;
    Hunter? hits;
    for (var step = 0; step < _mostSteps && !ball.isAtRest; step++) {
      final isHeard = ball.update(_step, grid);
      if (landing == null) {
        path.add((x: ball.position.x, y: ball.position.y, height: ball.height));
        hits = struckBy(ball);
      }
      if (isHeard) lastHeardAt = ball.position.clone();
      if (isHeard || hits != null) landing ??= ball.position.clone();
      if (hits != null) break;
    }
    landing ??= ball.position.clone();
    return AimedFlight._(
      path: path,
      landing: landing,
      lastHeardAt: lastHeardAt ?? landing,
      hits: hits,
    );
  }

  static const double _step = 1 / 60;
  static const int _mostSteps = 180;

  /// Points along the way to where it lands, evenly spread in time.
  final List<AimedPoint> path;

  /// Where it is first heard.
  final Vector2 landing;

  /// Where its last bounce brings whoever goes to look at it.
  final Vector2 lastHeardAt;

  /// Whoever is in its way, if anybody is.
  final Hunter? hits;
}

typedef AimedPoint = ({double x, double y, double height});

/// What would come of a throw, for a player who has yet to let go.
class AimedThrow {
  const AimedThrow({
    required this.flight,
    required this.answers,
    required this.bringsPast,
    required this.blocksTheWay,
  });

  final AimedFlight flight;

  /// What whoever hears it would do about it.
  final Map<Hunter, BallAnswer> answers;

  /// Whoever would come past the player on his way there, if anybody would.
  final Hunter? bringsPast;

  /// Whoever would end up where the player has to go, if anybody would.
  final Hunter? blocksTheWay;

  Vector2 get landing => flight.landing;
  Hunter? get hits => flight.hits;
  Iterable<Hunter> get heardBy => answers.keys;

  List<Hunter> whoWould(BallAnswer answer) => [
    for (final MapEntry(key: hunter, value: his) in answers.entries)
      if (his == answer) hunter,
  ];
}
