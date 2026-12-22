import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:vector_math/vector_math.dart';

enum GameEventType {
  shotFired,
  emptyClip,
  reloadStarted,
  wallHit,
  enemyHit,
  enemyDestroyed,
  enemyAlerted,
  boltFired,
  playerHurt,
  pickupCollected,
  cellCollected,
  weaponCollected,
  doorOpened,
  chargerUsed,
  extractionUnlocked,
}

class GameEvent {
  const GameEvent(this.type, this.position, {this.weapon, this.bearing = 0});

  final GameEventType type;
  final Vector2 position;
  final WeaponType? weapon;

  /// Radians clockwise from the player's view to the attacker, from -π to π.
  final double bearing;
}
