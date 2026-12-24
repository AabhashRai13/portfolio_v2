import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';

abstract class GameSettingsRepository {
  GameSettings read();

  void write(GameSettings settings);
}
