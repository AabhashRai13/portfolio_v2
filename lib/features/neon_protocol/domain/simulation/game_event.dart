import 'package:vector_math/vector_math.dart';

enum GameEventType {
  footstep,
  ballThrown,
  ballBounced,
  ballHit,
  ballTaken,
  itemTaken,
  exitOpened,
  doorOpened,
  hidden,
  leftHiding,
  suspicionRaised,
  whistleBlown,
  shouted,
  chaseBegan,
  weaponSwung,
  stoneShot,
  playerHurt,
  detentionGiven,
  alarmRang,
  extinguisherBurst,
  caught,
}

class GameEvent {
  const GameEvent(this.type, this.position);

  final GameEventType type;
  final Vector2 position;
}
