import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:vector_math/vector_math.dart';

/// A bag of marbles emptied onto the floor, which stay where they roll.
class SpiltMarbles {
  SpiltMarbles(Vector2 at) : position = at.clone();

  /// How far from the middle of them a foot still finds one.
  static const double radius = 0.7;

  final Vector2 position;
  final Set<Hunter> _whoKnowsOfThem = {};

  /// Whether he walks onto them unawares. Nobody does that twice.
  bool bringDown(Hunter hunter) =>
      hunter.hasMoved &&
      hunter.position.distanceTo(position) < radius &&
      _whoKnowsOfThem.add(hunter);
}
