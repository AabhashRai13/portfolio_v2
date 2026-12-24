import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';

enum GameSound {
  footstep('footstep.wav'),
  cane('cane.wav'),
  ballThrow('ball_throw.wav'),
  ballBounce('ball_bounce.wav'),
  ballTaken('ball_taken.wav'),
  itemTaken('item_taken.wav'),
  exitOpened('exit_opened.wav'),
  door('door.wav'),
  hide('hide.wav'),
  suspicion('suspicion.wav'),
  whistle('whistle.wav'),
  shout('shout.wav'),
  caught('caught.wav'),
  escaped('escaped.wav'),
  ambience('ambience.wav');

  const GameSound(this.file);

  final String file;
}

/// Being caught sounds as its screen appears instead.
GameSound? soundFor(GameEvent event) => switch (event.type) {
  GameEventType.footstep => GameSound.footstep,
  GameEventType.caneTapped => GameSound.cane,
  GameEventType.ballThrown => GameSound.ballThrow,
  GameEventType.ballBounced => GameSound.ballBounce,
  GameEventType.ballTaken => GameSound.ballTaken,
  GameEventType.itemTaken => GameSound.itemTaken,
  GameEventType.exitOpened => GameSound.exitOpened,
  GameEventType.doorOpened => GameSound.door,
  GameEventType.hidden || GameEventType.leftHiding => GameSound.hide,
  GameEventType.suspicionRaised => GameSound.suspicion,
  GameEventType.whistleBlown => GameSound.whistle,
  GameEventType.shouted => GameSound.shout,
  GameEventType.caught => null,
};
