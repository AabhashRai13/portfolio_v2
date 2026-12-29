import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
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

  /// One who has followed too many balls goes to see who throws them.
  sawThroughIt,
  cameRound,

  /// A teacher has caught one of the rivals on the premises, who runs for it.
  toldOff,
  sentPacking,
  wentForHelp,

  /// Somebody who nearly had the player has given him up.
  closeShave,

  /// Something other than feet has been heard, as far off as its weight in
  /// cells.
  noiseMade,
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
  const GameEvent(
    this.type,
    this.position, {
    this.hunter,
    this.weight = 1,
    this.cause,
  });

  final GameEventType type;
  final Vector2 position;

  /// Whoever it is about, where that is one of the hunters.
  final HunterProfile? hunter;

  /// How hard it lands beside others of its kind, up to 1.
  final double weight;

  /// What a hunter who heard something heard.
  final Giveaway? cause;

  /// Whether somebody has gone to look at a noise that the player made to
  /// draw him.
  bool get isADecoyTaken =>
      type == GameEventType.heardSomething && (cause?.isADecoy ?? false);
}
