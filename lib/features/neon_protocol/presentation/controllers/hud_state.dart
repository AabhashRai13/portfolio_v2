import 'package:equatable/equatable.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';

/// How much noise the player's feet make.
enum Noise {
  still,
  creeping,
  walking,
  running;

  factory Noise.of(Player player) {
    if (!player.isMoving) return still;
    return switch (player.pace) {
      Pace.creep => creeping,
      Pace.walk => walking,
      Pace.run => running,
    };
  }
}

/// Something the level asks for, and whether the player has it yet.
typedef ErrandItem = ({PickupType item, bool isHeld});

/// What the player is told about the level.
class HudState extends Equatable {
  const HudState({
    required this.objective,
    required this.noise,
    required this.isHiding,
    required this.balls,
    required this.interaction,
    this.location,
    this.isInCover = false,
    this.time = '0:00',
    this.health = healthSteps,
    this.detentions,
    this.items = const [],
    this.awareness = Awareness.unnoticed,
    this.suspicion = 0,
    this.message,
  });

  factory HudState.of(GameWorld world) => HudState(
    objective: world.objectiveTitle,
    location: world.location,
    time: stopwatchTime(world.elapsed),
    health: (world.player.health / Player.fullHealth * healthSteps).ceil(),
    detentions: world.level.detention == null ? null : world.detentions,
    noise: Noise.of(world.player),
    isHiding: world.player.isHiding,
    isInCover: world.cover.isUsedBy(world.player),
    balls: world.player.balls,
    items: [
      for (final errand in world.level.errands)
        (
          item: errand.item,
          isHeld: !world.remainingErrands.contains(errand),
        ),
    ],
    awareness: world.awareness,
    suspicion: (world.danger * suspicionSteps).ceil(),
    interaction: world.availableInteraction,
    message: world.message,
  );

  /// Suspicion is counted in steps, so that the HUD is not redrawn for every
  /// little change in it.
  static const int suspicionSteps = 6;
  static const int healthSteps = 5;

  final String objective;
  final String? location;

  /// How long the level has taken so far, as on a stopwatch.
  final String time;

  /// From 0 to [healthSteps].
  final int health;

  /// How many the player has been given, where the level gives any.
  final int? detentions;
  final Noise noise;
  final bool isHiding;

  /// Crouched behind something, or against a wall.
  final bool isInCover;
  final int balls;
  final List<ErrandItem> items;
  final Awareness awareness;

  /// From 0 to [suspicionSteps].
  final int suspicion;
  final Interaction? interaction;
  final Message? message;

  @override
  List<Object?> get props => [
    objective,
    location,
    time,
    health,
    detentions,
    noise,
    isHiding,
    isInCover,
    balls,
    items,
    awareness,
    suspicion,
    interaction,
    message,
  ];
}
