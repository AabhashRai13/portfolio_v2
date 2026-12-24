import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';

/// The sounds in `assets/audio/neon_protocol/`, credited there.
enum GameSound {
  footstep('footstep.wav'),
  ballThrow('ball_throw.wav'),
  ballBounce('ball_bounce.wav'),
  ballHit('ball_hit.wav'),
  ballTaken('ball_taken.wav'),
  itemTaken('item_taken.wav'),
  door('door.wav'),
  hide('hide.wav'),
  whistle('whistle.wav'),
  shout('shout.wav'),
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
  GameEventType.footstep => GameSound.footstep,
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
  GameEventType.shouted || GameEventType.chaseBegan => GameSound.shout,
  GameEventType.alarmRang => GameSound.alarmBell,
  GameEventType.extinguisherBurst => GameSound.spray,
  GameEventType.exitOpened ||
  GameEventType.suspicionRaised ||
  GameEventType.caught => null,
};
