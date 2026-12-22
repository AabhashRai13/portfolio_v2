import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_high_score_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/high_score.dart';

const _scoresKey = 'neonProtocol.highScores';
const _settingsKey = 'neonProtocol.settings';

HighScore scoreOf(int score, {int day = 1}) => HighScore(
  score: score,
  levelReached: 2,
  completed: false,
  achievedAt: DateTime.utc(2026, 12, day),
);

Map<String, String> blocked() => throw StateError('denied');

void main() {
  group('high scores', () {
    late Map<String, String> stored;
    late LocalHighScoreRepository repository;

    setUp(() {
      stored = {};
      repository = LocalHighScoreRepository(storage: () => stored);
    });

    test('keeps the ten best scores, best first', () {
      for (final score in [50, 120, 10, 90, 70, 110, 30, 100, 20, 60, 80, 40]) {
        repository.add(scoreOf(score));
      }
      final kept = [for (final entry in repository.read()) entry.score];
      expect(kept, [120, 110, 100, 90, 80, 70, 60, 50, 40, 30]);
      expect(repository.add(scoreOf(5)), repository.read());
      expect(repository.read(), hasLength(10));
    });

    test('of two equal scores the earlier ranks higher', () {
      repository
        ..add(scoreOf(50, day: 2))
        ..add(scoreOf(50));
      expect(repository.read(), [scoreOf(50), scoreOf(50, day: 2)]);
    });

    test('survive a reload in full', () {
      final score = HighScore(
        score: 4200,
        levelReached: 3,
        completed: true,
        achievedAt: DateTime(2026, 12, 23, 18, 30),
      );
      repository.add(score);
      final reloaded = LocalHighScoreRepository(storage: () => {...stored});
      expect(reloaded.read(), [score]);
    });

    test('bad entries are dropped and good ones kept', () {
      repository.add(scoreOf(50));
      final good = (jsonDecode(stored[_scoresKey]!) as List).single as Map;
      stored[_scoresKey] = jsonEncode([
        null,
        7,
        {...good, 'score': 'lots'},
        {...good, 'achievedAt': 'yesterday'},
        good,
        {...good}..remove('levelReached'),
      ]);
      expect(repository.read(), [scoreOf(50)]);
    });
  });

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
    final scores = LocalHighScoreRepository(storage: blocked)
      ..add(scoreOf(50))
      ..add(scoreOf(80));
    expect(scores.read(), [scoreOf(80), scoreOf(50)]);

    const louder = GameSettings(volume: 1);
    final settings = LocalGameSettingsRepository(storage: blocked)
      ..write(louder);
    expect(settings.read(), louder);
  });

  test('storage that works again takes over from memory', () {
    final stored = <String, String>{};
    var isBlocked = true;
    final scores = LocalHighScoreRepository(
      storage: () => isBlocked ? blocked() : stored,
    )..add(scoreOf(50));
    isBlocked = false;
    scores.add(scoreOf(80));
    final reloaded = LocalHighScoreRepository(storage: () => stored);
    expect(reloaded.read(), [scoreOf(80), scoreOf(50)]);
    stored.clear();
    expect(scores.read(), isEmpty);
  });

  test('corrupt or blocked storage falls back to defaults', () {
    final corrupt = {_scoresKey: '{oops', _settingsKey: '[]'};
    expect(LocalHighScoreRepository(storage: () => corrupt).read(), isEmpty);
    expect(
      LocalGameSettingsRepository(storage: () => corrupt).read(),
      const GameSettings(),
    );

    final score = scoreOf(50);
    expect(LocalHighScoreRepository(storage: blocked).read(), isEmpty);
    expect(LocalHighScoreRepository(storage: blocked).add(score), [score]);
    final settings = LocalGameSettingsRepository(storage: blocked)
      ..write(const GameSettings());
    expect(settings.read(), const GameSettings());
  });
}
