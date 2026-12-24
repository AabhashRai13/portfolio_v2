import 'package:vector_math/vector_math.dart';

enum GameEventType {
  footstep,
  caneTapped,
  ballThrown,
  ballBounced,
  ballTaken,
  itemTaken,
  exitOpened,
  doorOpened,
  hidden,
  leftHiding,
  suspicionRaised,
  whistleBlown,
  shouted,
  caught,
}

class GameEvent {
  const GameEvent(this.type, this.position);

  final GameEventType type;
  final Vector2 position;
}
