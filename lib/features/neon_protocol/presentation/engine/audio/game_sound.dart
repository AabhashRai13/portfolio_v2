import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';

/// The sounds in `assets/audio/neon_protocol/`, credited there. The school is
/// a place to listen in, so little in it is loud and nothing plays behind
/// them.
enum GameSound {
  ownStep('own_step', level: 0.3, takes: 3),
  staffStep('staff_step', level: 0.55, takes: 3),
  rivalStep('rival_step', level: 0.5, takes: 3),
  ballThrow('ball_throw', level: 0.35),
  ballBounce('ball_bounce', level: 0.6, takes: 2),
  ballHit('ball_hit', level: 0.6),
  ballTaken('ball_taken', level: 0.35),
  itemTaken('item_taken', level: 0.4),
  door('door', level: 0.45),
  hide('hide', level: 0.3),
  whistle('whistle', level: 0.4, cellsToHalfVolume: 10),
  shout('shout', level: 0.5, cellsToHalfVolume: 10),
  noticed('noticed', level: 0.45),
  chased('chased', level: 0.7),
  allClear('all_clear', level: 0.35),
  alarmBell('alarm_bell', level: 0.4, cellsToHalfVolume: 10),
  spray('spray', level: 0.5),
  caught('caught', level: 0.8),
  escaped('escaped', level: 0.6);

  const GameSound(
    this._name, {
    required this.level,
    this.takes = 1,
    this.cellsToHalfVolume = 4,
  });

  final String _name;

  /// How loud it is beside the others at its loudest, up to 1.
  final double level;

  /// Recordings of the same thing, played in turn so that no two running are
  /// alike.
  final int takes;

  /// What is meant to carry is heard farther off.
  final double cellsToHalfVolume;

  List<String> get files => [
    if (takes == 1)
      '$_name.wav'
    else
      for (var take = 1; take <= takes; take++) '${_name}_$take.wav',
  ];
}

/// Being caught sounds as its screen appears instead, and what is only seen
/// has no sound.
GameSound? soundFor(GameEvent event) => switch (event.type) {
  GameEventType.footstep => _stepOf(event.hunter),
  GameEventType.ownFootstep => GameSound.ownStep,
  GameEventType.ballThrown ||
  GameEventType.dusterThrown ||
  GameEventType.weaponSwung ||
  GameEventType.stoneShot => GameSound.ballThrow,
  GameEventType.ballBounced ||
  GameEventType.marblesSpilt => GameSound.ballBounce,
  GameEventType.ballHit ||
  GameEventType.fellOver ||
  GameEventType.shoved ||
  GameEventType.playerHurt => GameSound.ballHit,
  GameEventType.ballTaken => GameSound.ballTaken,
  GameEventType.itemTaken => GameSound.itemTaken,
  GameEventType.doorOpened => GameSound.door,
  GameEventType.hidden || GameEventType.leftHiding => GameSound.hide,
  GameEventType.whistleBlown ||
  GameEventType.detentionGiven => GameSound.whistle,
  GameEventType.chaseBegan when event.hunter?.isStaff ?? false => null,
  GameEventType.toldOff when event.hunter?.callsTheOthers ?? false =>
    GameSound.whistle,
  GameEventType.shouted ||
  GameEventType.chaseBegan ||
  GameEventType.wentForHelp => GameSound.shout,
  GameEventType.noticed => GameSound.noticed,
  GameEventType.chased => GameSound.chased,
  GameEventType.allClear ||
  GameEventType.closeShave ||
  GameEventType.outsmarted => GameSound.allClear,
  GameEventType.alarmRang => GameSound.alarmBell,
  GameEventType.extinguisherBurst ||
  GameEventType.dusterBurst => GameSound.spray,
  GameEventType.exitOpened ||
  GameEventType.heardSomething ||
  GameEventType.sawSomething ||
  GameEventType.lostSight ||
  GameEventType.checksHidingPlace ||
  GameEventType.gaveUp ||
  GameEventType.foundNothing ||
  GameEventType.sawThroughIt ||
  GameEventType.muttered ||
  GameEventType.chatted ||
  GameEventType.answered ||
  GameEventType.passedTheWord ||
  GameEventType.missedSomething ||
  GameEventType.cameRound ||
  GameEventType.toldOff ||
  GameEventType.sentPacking ||
  GameEventType.noiseMade ||
  GameEventType.caught => null,
};

/// The staff are in hard shoes and the rivals in trainers, so that the ear
/// can tell a detention coming from a beating.
GameSound _stepOf(HunterProfile? hunter) =>
    hunter?.isStaff ?? false ? GameSound.staffStep : GameSound.rivalStep;
