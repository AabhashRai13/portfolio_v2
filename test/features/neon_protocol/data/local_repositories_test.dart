import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_records_repository.dart';
import 'package:my_portfolio/features/neon_protocol/data/repositories/local_game_settings_repository.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/game_settings.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';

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

  group('records', () {
    late Map<String, String> stored;
    late LocalGameRecordsRepository repository;
    const card = ReportCard(seconds: 187.5, timesCaught: 1, grade: Grade.b);

    setUp(() {
      stored = {};
      repository = LocalGameRecordsRepository(storage: () => stored);
    });

    test('there is none for a level until one is saved', () {
      expect(repository.bestOf('Last Period'), isNull);
    });

    test('survive a reload, each level with its own', () {
      repository
        ..save('Last Period', card)
        ..save(
          'Detention',
          const ReportCard(seconds: 60, timesCaught: 0, grade: Grade.aPlus),
        );
      final reloaded = LocalGameRecordsRepository(storage: () => stored);
      final best = reloaded.bestOf('Last Period')!;
      expect(
        (best.seconds, best.timesCaught, best.grade),
        (card.seconds, card.timesCaught, card.grade),
      );
      expect(reloaded.bestOf('Detention')!.grade, Grade.aPlus);
    });

    test('a card keeps its three marks', () {
      repository.save(
        'Last Period',
        const ReportCard(
          seconds: 60,
          timesCaught: 1,
          grade: Grade.b,
          punctuality: Grade.a,
          conduct: Grade.b,
          stealth: Grade.d,
        ),
      );
      final best = repository.bestOf('Last Period')!;
      expect(
        (best.punctuality, best.conduct, best.stealth),
        (Grade.a, Grade.b, Grade.d),
      );
    });

    test('a card keeps its chases and its blows', () {
      repository.save(
        'Last Period',
        const ReportCard(
          seconds: 60,
          timesCaught: 1,
          grade: Grade.b,
          chases: 2,
          blowsTaken: 3,
        ),
      );
      final best = repository.bestOf('Last Period')!;
      expect((best.chases, best.blowsTaken), (2, 3));
    });

    test('a card keeps its close shaves', () {
      repository.save(
        'Last Period',
        const ReportCard(
          seconds: 60,
          timesCaught: 0,
          grade: Grade.a,
          closeShaves: 4,
        ),
      );
      expect(repository.bestOf('Last Period')!.closeShaves, 4);
    });

    test('extra credit adds up over attempts, each level with its own, and '
        'survives a reload', () {
      expect(repository.creditOf('Last Period'), isEmpty);
      repository
        ..addCredit('Last Period', {ExtraCredit.unseen})
        ..addCredit('Last Period', {ExtraCredit.prompt, ExtraCredit.unseen})
        ..addCredit('Another', {ExtraCredit.gentle});
      final reloaded = LocalGameRecordsRepository(storage: () => stored);
      expect(reloaded.creditOf('Last Period'), {
        ExtraCredit.unseen,
        ExtraCredit.prompt,
      });
      expect(reloaded.creditOf('Another'), {ExtraCredit.gentle});
    });

    test('credit that cannot be read counts as none, and a better card does '
        'not wipe what was earned', () {
      stored['neonProtocol.credit'] = jsonEncode({
        'Last Period': ['unseen', 'no such credit', 7],
      });
      expect(repository.creditOf('Last Period'), {ExtraCredit.unseen});
      repository.save('Last Period', card);
      expect(repository.creditOf('Last Period'), {ExtraCredit.unseen});
    });

    test('a record from before the subjects still loads', () {
      stored['neonProtocol.records'] = jsonEncode({
        'Last Period': {'seconds': 60, 'timesCaught': 2, 'grade': 'c'},
      });
      final best = repository.bestOf('Last Period')!;
      expect((best.seconds, best.timesCaught, best.grade), (60, 2, Grade.c));
      expect(
        (best.punctuality, best.conduct, best.stealth),
        (null, null, null),
      );
      expect((best.chases, best.blowsTaken), (null, null));
    });

    test('one that cannot be read counts as none', () {
      stored['neonProtocol.records'] = jsonEncode({
        'Last Period': {'seconds': 'fast', 'timesCaught': 0, 'grade': 'a'},
        'Detention': {'seconds': 60, 'timesCaught': 0, 'grade': 'z'},
      });
      expect(repository.bestOf('Last Period'), isNull);
      expect(repository.bestOf('Detention'), isNull);
      stored['neonProtocol.records'] = '[]';
      expect(repository.bestOf('Last Period'), isNull);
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
