import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_high_score_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';

import 'test_levels.dart';

const double frame = 1 / 60;

final DateTime sessionTime = DateTime.utc(2026, 12, 23);

NeonProtocolController sessionOf(
  List<LevelDefinition> levels, {
  Map<String, String>? storage,
  bool systemReducesMotion = false,
}) {
  final stored = storage ?? {};
  return NeonProtocolController(
    settingsRepository: LocalGameSettingsRepository(storage: () => stored),
    highScoreRepository: LocalHighScoreRepository(storage: () => stored),
    levels: levels,
    clock: () => sessionTime,
    systemReducesMotion: () => systemReducesMotion,
  );
}

/// The player starts beside the only cell, with the extraction point behind it.
final LevelDefinition quickLevel = levelOf(['#####', '#PcX#', '#####']);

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

void loseLevel(NeonProtocolController controller) {
  controller.world!.player.takeDamage(1000);
  controller.tick(frame);
}
