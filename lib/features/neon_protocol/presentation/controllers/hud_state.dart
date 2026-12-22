import 'package:equatable/equatable.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';

/// What the player is told about the level, rounded for display.
class HudState extends Equatable {
  const HudState({
    required this.health,
    required this.shield,
    required this.clip,
    required this.reserve,
    required this.weapon,
    required this.isReloading,
    required this.score,
    required this.objective,
    required this.interaction,
  });

  /// Rounds health up, so that it only reads zero once the player is destroyed.
  factory HudState.of(GameWorld world) {
    final player = world.player;
    final weapons = player.weapons;
    return HudState(
      health: player.health.ceil(),
      shield: player.shield.ceil(),
      clip: weapons.clip,
      reserve: weapons.reserve,
      weapon: weapons.current,
      isReloading: weapons.isReloading,
      score: world.score,
      objective: world.objective,
      interaction: world.availableInteraction,
    );
  }

  final int health;
  final int shield;
  final int clip;

  /// Null when the weapon never runs out.
  final int? reserve;
  final WeaponType weapon;
  final bool isReloading;
  final int score;
  final String objective;
  final Interaction? interaction;

  @override
  List<Object?> get props => [
    health,
    shield,
    clip,
    reserve,
    weapon,
    isReloading,
    score,
    objective,
    interaction,
  ];
}
