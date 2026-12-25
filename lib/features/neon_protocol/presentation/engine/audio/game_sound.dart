import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';

/// The sounds in `assets/audio/neon_protocol/`, credited there.
enum GameSound {
  footstep('footstep.wav'),
  footstepLow('footstep_low.wav'),
  footstepStub('footstep_stub.wav'),
  footstepSlink('footstep_slink.wav'),
  ballThrow('ball_throw.wav'),
  ballBounce('ball_bounce.wav'),
  ballHit('ball_hit.wav'),
  ballTaken('ball_taken.wav'),
  itemTaken('item_taken.wav'),
  door('door.wav'),
  hide('hide.wav'),
  whistle('whistle.wav'),
  shout('shout.wav'),
  noticed('noticed.wav'),
  chased('chased.wav'),
  allClear('all_clear.wav'),
  alarmBell('alarm_bell.wav'),
  spray('spray.wav'),
  caught('caught.wav'),
  escaped('escaped.wav'),
  ambience('ambience.wav');

  const GameSound(this.file);

  final String file;
}

/// Being caught sounds as its screen appears instead, and what is only seen
/// has no sound.
GameSound? soundFor(GameEvent event) => switch (event.type) {
  GameEventType.footstep => _footstepOf(event.hunter),
  GameEventType.ownFootstep => GameSound.footstep,
  GameEventType.ballThrown ||
  GameEventType.weaponSwung ||
  GameEventType.stoneShot => GameSound.ballThrow,
  GameEventType.ballBounced => GameSound.ballBounce,
  GameEventType.ballHit || GameEventType.playerHurt => GameSound.ballHit,
  GameEventType.ballTaken => GameSound.ballTaken,
  GameEventType.itemTaken => GameSound.itemTaken,
  GameEventType.doorOpened => GameSound.door,
  GameEventType.hidden || GameEventType.leftHiding => GameSound.hide,
  GameEventType.whistleBlown ||
  GameEventType.detentionGiven => GameSound.whistle,
  GameEventType.chaseBegan when event.hunter?.isStaff ?? false => null,
  GameEventType.shouted || GameEventType.chaseBegan => GameSound.shout,
  GameEventType.noticed => GameSound.noticed,
  GameEventType.chased => GameSound.chased,
  GameEventType.allClear => GameSound.allClear,
  GameEventType.alarmRang => GameSound.alarmBell,
  GameEventType.extinguisherBurst => GameSound.spray,
  GameEventType.exitOpened ||
  GameEventType.heardSomething ||
  GameEventType.sawSomething ||
  GameEventType.lostSight ||
  GameEventType.checksHidingPlace ||
  GameEventType.gaveUp ||
  GameEventType.foundNothing ||
  GameEventType.cameRound ||
  GameEventType.caught => null,
};

GameSound _footstepOf(HunterProfile? hunter) => switch (hunter) {
  HunterProfile.grimsby || HunterProfile.moose => GameSound.footstepLow,
  HunterProfile.stub => GameSound.footstepStub,
  HunterProfile.slink => GameSound.footstepSlink,
  HunterProfile.stroud || null => GameSound.footstep,
};
