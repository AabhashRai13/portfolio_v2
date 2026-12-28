import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_records_repository.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';

import 'test_levels.dart';

const double frame = 1 / 60;

NeonProtocolController sessionOf(
  List<LevelDefinition> levels, {
  Map<String, String>? storage,
  bool systemReducesMotion = false,
}) {
  final stored = storage ?? {};
  return NeonProtocolController(
    settingsRepository: LocalGameSettingsRepository(storage: () => stored),
    recordsRepository: LocalGameRecordsRepository(storage: () => stored),
    levels: levels,
    systemReducesMotion: () => systemReducesMotion,
  );
}

/// The player starts beside the only keys, with the way out behind them.
final LevelDefinition quickLevel = levelOf(['#####', '#PkX#', '#####']);

/// The keys are on the way to the phone, and both are wanted.
final LevelDefinition twoErrands = levelOf(
  ['#########', '#Pk...pX#', '#########'],
  errands: [
    findKeys,
    const Errand(
      item: PickupType.phone,
      objective: 'Take a phone',
      reply: Message('Rice', 'Got it.'),
    ),
  ],
);

/// Walks east in [twoErrands] until the keys are taken.
void takeKeys(NeonProtocolController controller) {
  controller.world!.player.angle = 0;
  controller.intent.forward = 1;
  while (controller.world!.checkpoint == null) {
    controller.tick(frame);
  }
  controller.intent.forward = 0;
}

/// Walks through [quickLevel] until it ends.
void winLevel(NeonProtocolController controller) {
  controller.world!.player.angle = 0;
  controller.intent.forward = 1;
  for (var i = 0; i < 120; i++) {
    if (controller.screen != GameScreen.playing) return;
    controller.tick(frame);
  }
  throw StateError('The level never ended');
}

/// A teacher only has to get hold of the player. A rival has to land the
/// blow that finishes him, and came after him for what [drewHim] and
/// [madeHimSure].
void loseLevel(
  NeonProtocolController controller, {
  HunterProfile to = HunterProfile.stroud,
  Giveaway? drewHim,
  Giveaway? madeHimSure,
}) {
  final world = controller.world!;
  final hunter =
      Hunter(
          profile: to,
          position: world.player.position.clone(),
          grid: world.grid,
        )
        ..drawnBy = drewHim
        ..sureBy = madeHimSure;
  world.hunters.add(hunter);
  if (to.weapon != null) {
    world.player.health = 1;
    hunter
      ..enter(HunterState.chasing)
      ..windUp = frame / 2;
  }
  controller.tick(frame);
}
