import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';

enum GameSound {
  pulseShot('pulse_shot.wav'),
  repeaterShot('repeater_shot.wav'),
  lanceShot('lance_shot.wav'),
  emptyClip('empty_clip.wav'),
  reload('reload.wav'),
  wallHit('wall_hit.wav'),
  enemyHit('enemy_hit.wav'),
  enemyDestroyed('enemy_destroyed.wav'),
  enemyAlert('enemy_alert.wav'),
  boltShot('bolt_shot.wav'),
  playerHurt('player_hurt.wav'),
  pickup('pickup.wav'),
  cell('cell.wav'),
  door('door.wav'),
  charger('charger.wav'),
  unlocked('unlocked.wav'),
  missionComplete('mission_complete.wav'),
  gameOver('game_over.wav'),
  ambience('ambience.wav');

  const GameSound(this.file);

  final String file;
}

GameSound? soundFor(GameEvent event) => switch (event.type) {
  GameEventType.shotFired => _shotOf(event.weapon),
  GameEventType.emptyClip => GameSound.emptyClip,
  GameEventType.reloadStarted => GameSound.reload,
  GameEventType.wallHit => GameSound.wallHit,
  GameEventType.enemyHit => GameSound.enemyHit,
  GameEventType.enemyDestroyed => GameSound.enemyDestroyed,
  GameEventType.enemyAlerted => GameSound.enemyAlert,
  GameEventType.boltFired => GameSound.boltShot,
  GameEventType.playerHurt => GameSound.playerHurt,
  GameEventType.pickupCollected ||
  GameEventType.weaponCollected => GameSound.pickup,
  GameEventType.cellCollected => GameSound.cell,
  GameEventType.doorOpened => GameSound.door,
  GameEventType.chargerUsed => GameSound.charger,
  GameEventType.extractionUnlocked => GameSound.unlocked,
};

GameSound? _shotOf(WeaponType? weapon) => switch (weapon) {
  WeaponType.pulseBlaster => GameSound.pulseShot,
  WeaponType.arcRepeater => GameSound.repeaterShot,
  WeaponType.railLance => GameSound.lanceShot,
  null => null,
};
