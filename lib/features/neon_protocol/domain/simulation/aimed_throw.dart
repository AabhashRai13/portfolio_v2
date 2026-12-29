import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:vector_math/vector_math.dart';

/// What would come of a throw, for a player who has yet to let go.
class AimedThrow {
  const AimedThrow({
    required this.path,
    required this.landing,
    required this.hits,
    required this.heardBy,
  });

  /// Points along the way, evenly spread in time.
  final List<({double x, double y, double height})> path;

  /// Where it is first heard.
  final Vector2 landing;

  /// Whoever is in its way, if anybody is.
  final Hunter? hits;
  final List<Hunter> heardBy;
}
