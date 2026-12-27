import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:vector_math/vector_math.dart';

enum GameEventType {
  footstep,
  ownFootstep,
  ballThrown,
  ballBounced,
  ballHit,
  ballTaken,
  marblesSpilt,
  fellOver,
  dusterThrown,
  dusterBurst,
  shoved,
  itemTaken,
  exitOpened,
  doorOpened,
  hidden,
  leftHiding,
  heardSomething,
  sawSomething,
  chaseBegan,
  lostSight,
  checksHidingPlace,
  gaveUp,
  foundNothing,
  cameRound,
  noticed,
  chased,
  allClear,
  whistleBlown,
  shouted,
  weaponSwung,
  stoneShot,
  playerHurt,
  detentionGiven,
  alarmRang,
  extinguisherBurst,
  caught,
}

class GameEvent {
  const GameEvent(this.type, this.position, {this.hunter, this.weight = 1});

  final GameEventType type;
  final Vector2 position;

  /// Whoever it is about, where that is one of the hunters.
  final HunterProfile? hunter;

  /// How hard it lands beside others of its kind, up to 1.
  final double weight;
}
