import 'package:my_portfolio/features/bunk/data/repositories/local_json_store.dart';
import 'package:my_portfolio/features/bunk/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/bunk/domain/repositories/game_settings_repository.dart';

class LocalGameSettingsRepository implements GameSettingsRepository {
  // Players' settings are already saved under the game's first name.
  LocalGameSettingsRepository({Map<String, String> Function()? storage})
    : _store = LocalJsonStore('neonProtocol.settings', storage: storage);

  static const GameSettings _defaults = GameSettings();

  final LocalJsonStore _store;

  @override
  GameSettings read() => switch (_store.read()) {
    final Map<String, dynamic> json => _decode(json).clamped(),
    _ => _defaults,
  };

  @override
  void write(GameSettings settings) => _store.write({
    'sensitivity': settings.sensitivity,
    'volume': settings.volume,
    'quality': settings.quality.name,
    'reducedMotion': settings.reducedMotion,
    'fieldOfView': settings.fieldOfView,
  });

  GameSettings _decode(Map<String, dynamic> json) => GameSettings(
    sensitivity: _number(json['sensitivity']) ?? _defaults.sensitivity,
    volume: _number(json['volume']) ?? _defaults.volume,
    quality:
        GraphicsQuality.values.asNameMap()[json['quality']] ??
        _defaults.quality,
    reducedMotion: switch (json['reducedMotion']) {
      final bool isReduced => isReduced,
      _ => _defaults.reducedMotion,
    },
    fieldOfView: _number(json['fieldOfView']) ?? _defaults.fieldOfView,
  );

  static double? _number(Object? value) =>
      value is num ? value.toDouble() : null;
}
