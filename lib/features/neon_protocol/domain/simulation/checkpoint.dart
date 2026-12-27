import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:vector_math/vector_math.dart';

/// Where a caught player goes on from, with what he had there.
class Checkpoint {
  const Checkpoint({
    required this.position,
    required this.angle,
    required this.itemsHeld,
    required this.balls,
    required this.marbles,
    required this.dusters,
  });

  final Vector2 position;
  final double angle;
  final Set<PickupType> itemsHeld;
  final int balls;
  final int marbles;
  final int dusters;
}
