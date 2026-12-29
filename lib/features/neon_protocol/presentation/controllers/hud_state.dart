import 'package:equatable/equatable.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/aimed_throw.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/lessons.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';

/// How much noise the player's feet make.
enum Noise {
  still,
  crawling,
  creeping,
  walking,
  running;

  factory Noise.of(Player player) {
    if (!player.isMoving) return still;
    return switch (player.pace) {
      Pace.crawl => crawling,
      Pace.creep || Pace.sidle => creeping,
      Pace.walk => walking,
      Pace.run => running,
    };
  }
}

/// Something the level asks for, and whether the player has it yet.
typedef ErrandItem = ({PickupType item, bool isHeld});

/// What would come of a throw, and whether that is what he wants.
typedef Forecast = ({String words, bool isWarning});

/// What the player is told about the level.
class HudState extends Equatable {
  const HudState({
    required this.objective,
    required this.noise,
    required this.isHiding,
    required this.balls,
    required this.interaction,
    this.location,
    this.marbles = 0,
    this.dusters = 0,
    this.concealment,
    this.isCoastClear = false,
    this.isOverheard = false,
    this.undoing,
    this.lesson,
    this.aim,
    this.distraction,
    this.triumph,
    this.isWorthLeaning = false,
    this.isWorthShoving = false,
    this.isListenedFor = false,
    this.breath = breathSteps,
    this.time = '0:00',
    this.health = healthSteps,
    this.detentions,
    this.items = const [],
    this.awareness = Awareness.unnoticed,
    this.suspicion = 0,
    this.message,
  });

  factory HudState.of(GameWorld world, {Lesson? lesson}) => HudState(
    objective: world.objectiveTitle,
    location: world.location,
    time: stopwatchTime(world.elapsed),
    health: (world.player.health / Player.fullHealth * healthSteps).ceil(),
    detentions: world.level.detention == null ? null : world.detentions,
    noise: Noise.of(world.player),
    isHiding: world.player.isHiding,
    concealment: world.concealment,
    isCoastClear: world.isCoastClear,
    isOverheard: world.isOverheard,
    undoing: switch (world.freshUndoing) {
      final undoing? => tellOf(undoing),
      null => null,
    },
    lesson: world.aimedThrow == null ? lesson : null,
    aim: switch (world.aimedThrow) {
      final aimed? => _foretell(aimed),
      null => null,
    },
    distraction: world.distraction,
    triumph: world.freshTriumph,
    isWorthLeaning: world.isWorthLeaning,
    isWorthShoving: world.isWorthShoving,
    isListenedFor: world.isListenedFor,
    breath: (world.player.breath * breathSteps).ceil(),
    balls: world.player.balls,
    marbles: world.player.marbles,
    dusters: world.player.dusters,
    items: [
      for (final errand in world.level.errands)
        (
          item: errand.item,
          isHeld: !world.remainingErrands.contains(errand),
        ),
      if (world.level.backWay case final backWay? when world.hasTheOpener)
        (item: backWay.opener, isHeld: true),
    ],
    awareness: world.awareness,
    suspicion: (world.danger * suspicionSteps).ceil(),
    interaction: world.availableInteraction,
    message: world.message,
  );

  static Forecast _foretell(AimedThrow aimed) {
    if (aimed.bringsPast case final hunter?) {
      return (
        words: 'Too near: ${hunter.profile.fullName} would come past you',
        isWarning: true,
      );
    }
    return (words: _whoGoesTo(aimed), isWarning: aimed.heardBy.isEmpty);
  }

  static String _whoGoesTo(AimedThrow aimed) {
    if (aimed.hits case final hunter?) {
      return 'Right at ${hunter.profile.fullName}';
    }
    final names = [
      for (final hunter in aimed.heardBy) hunter.profile.fullName,
    ];
    return switch (names) {
      [] => 'Nobody will hear it there',
      [final only] => '$only will go and look',
      [...final others, final last] =>
        '${others.join(', ')} and $last will go and look',
    };
  }

  /// Suspicion is counted in steps, so that the HUD is not redrawn for every
  /// little change in it.
  static const int suspicionSteps = 6;
  static const int healthSteps = 5;
  static const int breathSteps = 6;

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

  /// How well he is kept from whoever is about, while somebody is.
  final Concealment? concealment;

  /// Whether he could leave his hiding place with nobody the wiser.
  final bool isCoastClear;

  /// Whether somebody hears his feet.
  final bool isOverheard;

  /// How the chase that has just begun came about.
  final String? undoing;

  /// What he might try now, that he has not tried before.
  final Lesson? lesson;

  /// What would come of the throw that he is aiming.
  final Forecast? aim;

  /// Who has gone to look at a ball, and whether that is of any use to him.
  final Distraction? distraction;

  /// How he has just got the better of somebody.
  final Triumph? triumph;
  final bool isWorthLeaning;
  final bool isWorthShoving;

  /// Whether to hold his breath in his hiding place, and how much of it he
  /// has left, from 0 to [breathSteps].
  final bool isListenedFor;
  final int breath;
  final int balls;

  /// Bags of them.
  final int marbles;
  final int dusters;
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
    concealment,
    isCoastClear,
    isOverheard,
    undoing,
    lesson,
    aim,
    distraction,
    triumph,
    isWorthLeaning,
    isWorthShoving,
    isListenedFor,
    breath,
    balls,
    marbles,
    dusters,
    items,
    awareness,
    suspicion,
    interaction,
    message,
  ];
}
