import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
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
    levels: levels,
    systemReducesMotion: () => systemReducesMotion,
  );
}

/// The player starts beside the only keys, with the way out behind them.
final LevelDefinition quickLevel = levelOf(['#####', '#PkX#', '#####']);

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

void loseLevel(
  NeonProtocolController controller, {
  HunterProfile to = HunterProfile.stroud,
}) {
  final world = controller.world!;
  world.hunters.add(
    Hunter(
      profile: to,
      position: world.player.position.clone(),
      grid: world.grid,
    ),
  );
  controller.tick(frame);
}
