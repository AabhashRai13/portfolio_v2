import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

import '../../helpers/fake_audio_platform.dart';

const _allPlayers = 23;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudioPlatform platform;
  late FlameSoundPlayer player;

  setUp(() {
    platform = FakeAudioPlatform()..provideFiles();
    player = FlameSoundPlayer();
  });

  Future<void> loadAll() => GameSound.values.map(player.load).wait;

  Future<void> step() => player.play(GameSound.footstep, 0.5);

  Future<void> wait(int milliseconds) =>
      Future.delayed(Duration(milliseconds: milliseconds));

  group('players', () {
    test('are all made while loading, none while playing', () async {
      await loadAll();
      expect(platform.livePlayers, hasLength(_allPlayers));
      for (var i = 0; i < 20; i++) {
        for (final sound in GameSound.values) {
          if (sound != GameSound.ambience) await player.play(sound, 1);
        }
      }
      expect(platform.count('create'), _allPlayers);

      await player.dispose();
      expect(platform.livePlayers, isEmpty);
    });

    test('are made one at a time, to spare the frames', () async {
      final loading = loadAll();
      await pumpEventQueue();
      expect(platform.livePlayers.length, lessThan(3));
      await loading;
      await player.dispose();
    });

    test('never ask for their position', () async {
      await loadAll();
      await step();
      await player.startLoop(GameSound.ambience, 1);
      await player.dispose();
      expect(platform.count('getCurrentPosition'), 0);
    });
  });

  group('an effect', () {
    test('restarts the player that started longest ago', () async {
      await player.load(GameSound.footstep);
      for (var i = 0; i < 6; i++) {
        await step();
      }
      final firstRound = platform.starts.take(2).toList();
      expect(firstRound.toSet(), hasLength(2));
      expect(platform.starts.skip(2), [...firstRound, ...firstRound]);
      await player.dispose();
    });

    test('has its place before it starts', () async {
      await player.load(GameSound.door);
      platform.calls.clear();
      await player.play(GameSound.door, 1, balance: -0.8);
      expect(platform.balances.values.single, -0.8);
      expect(platform.calls.last, 'resume');

      await player.play(GameSound.door, 1);
      expect(platform.balances.values.single, 0);
      await player.dispose();
    });

    test('a player that refuses balance still plays', () async {
      await player.load(GameSound.footstep);
      platform.refusesBalance = true;
      await player.play(GameSound.footstep, 0.5, balance: 0.8);
      expect(platform.count('setBalance'), 1);
      expect(platform.starts, hasLength(1));
      expect(platform.volumes[platform.starts.single], 0.5);
      await player.dispose();
    });

    test('plays again after a start that never settled', () async {
      await player.load(GameSound.door);
      platform.neverStarts = true;
      final hanging = player.play(GameSound.door, 1);
      await pumpEventQueue();
      await player.play(GameSound.door, 1);
      expect(platform.starts, hasLength(1), reason: 'one attempt at a time');

      await hanging;
      expect(platform.volumes.values.single, 0, reason: 'too late to hear');
      platform.neverStarts = false;
      await player.play(GameSound.door, 1);
      expect(platform.starts, hasLength(2));
      expect(platform.volumes.values.single, 1);
      await player.dispose();
      expect(platform.livePlayers, isEmpty);
    });

    test('plays again after a refusal', () async {
      await player.load(GameSound.door);
      platform.refusesToPlay = true;
      await expectLater(
        player.play(GameSound.door, 1),
        throwsA(isA<PlatformException>()),
      );
      platform.refusesToPlay = false;
      await player.play(GameSound.door, 1);
      expect(platform.starts, hasLength(2));
      await player.dispose();
    });
  });

  group('a failed load releases its players', () {
    for (final loads in [0, 1]) {
      test('when the answer to number ${loads + 1} is no sound', () async {
        platform.soundLoads = loads;
        for (var visit = 0; visit < 3; visit++) {
          await expectLater(
            player.load(GameSound.footstep),
            throwsA(anything),
          );
          expect(platform.livePlayers, isEmpty);
          platform.calls.clear();
        }
        platform.soundLoads = null;
        await player.load(GameSound.footstep);
        await player.play(GameSound.footstep, 1);
        expect(platform.livePlayers, hasLength(2));
        await player.dispose();
      });
    }

    test('also for the ambience', () async {
      platform.soundLoads = 0;
      await expectLater(player.load(GameSound.ambience), throwsA(anything));
      expect(platform.livePlayers, isEmpty);
      await player.startLoop(GameSound.ambience, 1);
      expect(platform.starts, isEmpty);
    });

    test('and makes none for a file that does not arrive', () async {
      platform.withdrawFiles();
      await expectLater(player.load(GameSound.door), throwsA(anything));
      expect(platform.calls, isEmpty);
    });
  });

  group('leaving', () {
    test('releases players whose data never comes', () async {
      platform.isSlow = true;
      final loading = loadAll().then<void>((_) {}, onError: (_) {});
      await wait(100);
      expect(platform.livePlayers, isNotEmpty);
      await player.dispose();
      expect(platform.livePlayers, isEmpty);
      await loading;
      expect(platform.livePlayers, isEmpty);
      expect(platform.starts, isEmpty);
    });
  });

  group('the loop', () {
    setUp(() => player.load(GameSound.ambience));
    tearDown(() => player.dispose());

    test('changes volume without starting again', () async {
      await player.startLoop(GameSound.ambience, 0.2);
      await player.startLoop(GameSound.ambience, 0.6);
      expect(platform.starts, hasLength(1));
      expect(platform.volumes.values.single, 0.6);
      await player.stopLoop();
      await player.startLoop(GameSound.ambience, 0.6);
      expect(platform.starts, hasLength(2));
    });

    test('stays quiet if its start settles only after the stop', () async {
      platform.neverStarts = true;
      final starting = player.startLoop(GameSound.ambience, 0.7);
      await pumpEventQueue();
      await player.stopLoop();
      expect(platform.volumes.values.single, 0);
      platform.calls.clear();

      platform.letPendingStartsGo();
      await starting;
      expect(platform.calls, ['pause']);
      expect(platform.volumes.values.single, 0);
    });

    test('plays on if it was wanted again before the start settled', () async {
      platform.neverStarts = true;
      final starting = player.startLoop(GameSound.ambience, 0.7);
      await pumpEventQueue();
      await player.stopLoop();
      final startingAgain = player.startLoop(GameSound.ambience, 0.7);
      await pumpEventQueue();
      platform.calls.clear();
      platform.letPendingStartsGo();
      await [starting, startingAgain].wait;
      expect(platform.calls, isNot(contains('pause')));
      expect(platform.volumes.values.single, 0.7);
    });
  });
}
