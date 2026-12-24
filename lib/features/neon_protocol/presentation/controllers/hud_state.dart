import 'package:equatable/equatable.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';

/// What the player is told about the level.
class HudState extends Equatable {
  const HudState({
    required this.objective,
    required this.pace,
    required this.isHiding,
    required this.balls,
    required this.interaction,
    this.message,
  });

  factory HudState.of(GameWorld world) => HudState(
    objective: world.objective,
    pace: world.player.pace,
    isHiding: world.player.isHiding,
    balls: world.player.balls,
    interaction: world.availableInteraction,
    message: world.message,
  );

  final String objective;
  final Pace pace;
  final bool isHiding;
  final int balls;
  final Interaction? interaction;
  final Message? message;

  @override
  List<Object?> get props => [
    objective,
    pace,
    isHiding,
    balls,
    interaction,
    message,
  ];
}
