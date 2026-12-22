import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:vector_math/vector_math.dart';

class Pickup {
  Pickup({required this.type, required this.position});

  final PickupType type;
  final Vector2 position;
  bool collected = false;
}
