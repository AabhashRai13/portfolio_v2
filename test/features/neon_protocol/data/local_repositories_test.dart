import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';

const _settingsKey = 'neonProtocol.settings';

Map<String, String> blocked() => throw StateError('denied');

void main() {
  group('settings', () {
    late Map<String, String> stored;
    late LocalGameSettingsRepository repository;

    setUp(() {
      stored = {};
      repository = LocalGameSettingsRepository(storage: () => stored);
    });

    test('are the defaults until some are saved', () {
      expect(repository.read(), const GameSettings());
    });

    test('survive a reload in full', () {
      for (final reducedMotion in [true, false, null]) {
        final settings = GameSettings(
          sensitivity: 1.5,
          volume: 0.25,
          quality: GraphicsQuality.low,
          reducedMotion: reducedMotion,
          fieldOfView: 80,
        );
        repository.write(settings);
        expect(repository.read(), settings);
      }
    });

    test('bad values fall back one by one', () {
      stored[_settingsKey] = jsonEncode({
        'sensitivity': 'fast',
        'volume': 0,
        'quality': 'ultra',
        'reducedMotion': 1,
        'fieldOfView': 90,
      });
      expect(repository.read(), const GameSettings(volume: 0, fieldOfView: 90));
    });

    test('out-of-range values are clamped', () {
      stored[_settingsKey] = jsonEncode({
        'sensitivity': 99,
        'volume': -1,
        'fieldOfView': 10,
      });
      expect(
        repository.read(),
        const GameSettings(sensitivity: 2.5, volume: 0, fieldOfView: 60),
      );
    });
  });

  test('blocked storage still remembers until the page closes', () {
    const louder = GameSettings(volume: 1);
    final settings = LocalGameSettingsRepository(storage: blocked)
      ..write(louder);
    expect(settings.read(), louder);
  });

  test('storage that works again takes over from memory', () {
    final stored = <String, String>{};
    var isBlocked = true;
    final settings = LocalGameSettingsRepository(
      storage: () => isBlocked ? blocked() : stored,
    )..write(const GameSettings(volume: 1));
    isBlocked = false;
    const quieter = GameSettings(volume: 0.1);
    settings.write(quieter);
    final reloaded = LocalGameSettingsRepository(storage: () => stored);
    expect(reloaded.read(), quieter);
  });

  test('corrupt or blocked storage falls back to defaults', () {
    final corrupt = {_settingsKey: '[]'};
    expect(
      LocalGameSettingsRepository(storage: () => corrupt).read(),
      const GameSettings(),
    );

    final settings = LocalGameSettingsRepository(storage: blocked)
      ..write(const GameSettings());
    expect(settings.read(), const GameSettings());
  });
}
