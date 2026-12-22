import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';

import '../../helpers/fake_audio_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAudioPlatform platform;
  late FlameSoundPlayer player;

  setUp(() {
    platform = FakeAudioPlatform();
    player = FlameSoundPlayer();
  });

  Future<void> loadAll() async {
    platform.provideFiles();
    await GameSound.values.map(player.load).wait;
  }

  Future<void> shoot() => player.play(GameSound.repeaterShot, 0.5);

  test('each sound gets one player, and leaving releases them all', () async {
    await loadAll();
    expect(platform.livePlayers, hasLength(GameSound.values.length));
    await player.dispose();
    expect(platform.livePlayers, isEmpty);
  });

  test('players are made one at a time, to spare the frames', () async {
    platform.provideFiles();
    final loading = GameSound.values.map(player.load).wait;
    await pumpEventQueue();
    expect(platform.livePlayers.length, lessThan(3));
    await loading;
    await player.dispose();
  });

  test('one sound never takes more than 4 players', () async {
    await loadAll();
    for (var i = 0; i < 10; i++) {
      await shoot();
    }
    expect(platform.count('resume'), 4);
    expect(platform.livePlayers, hasLength(GameSound.values.length + 3));

    platform.finishSounds();
    await pumpEventQueue();
    await shoot();
    expect(platform.count('resume'), 5);
    expect(platform.livePlayers, hasLength(GameSound.values.length + 3));

    await player.dispose();
    expect(platform.livePlayers, isEmpty);
  });

  test('leaving while sounds load releases them once they have', () async {
    platform.isSlow = true;
    final loading = loadAll().then<void>((_) {}, onError: (_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(platform.livePlayers, isNotEmpty);
    await player.dispose();
    platform.deliverData();
    await loading;
    await pumpEventQueue();
    expect(platform.livePlayers, isEmpty);
    expect(platform.count('resume'), 0);
  });

  test('a file that does not arrive costs no player', () async {
    await expectLater(player.load(GameSound.door), throwsA(anything));
    await expectLater(player.load(GameSound.ambience), throwsA(anything));
    expect(platform.livePlayers, isEmpty);
    await player.play(GameSound.door, 1);
    await player.startLoop(GameSound.ambience, 1);
    expect(platform.calls, isEmpty);
  });

  test('players that the browser refuses are released too', () async {
    await loadAll();
    platform.refusesToPlay = true;
    for (var i = 0; i < 10; i++) {
      await expectLater(shoot(), i < 4 ? throwsA(anything) : completes);
      await expectLater(
        player.startLoop(GameSound.ambience, 1),
        throwsA(isA<PlatformException>()),
      );
      await player.stopLoop();
    }
    expect(platform.livePlayers, hasLength(GameSound.values.length + 3));
    await player.dispose();
    expect(platform.livePlayers, isEmpty);
  });

  test('a playing loop changes volume without starting again', () async {
    await loadAll();
    await player.startLoop(GameSound.ambience, 0.2);
    await player.startLoop(GameSound.ambience, 0.6);
    expect(platform.count('resume'), 1);
    expect(platform.count('setVolume'), 2);
    await player.stopLoop();
    expect(platform.count('pause'), 1);
    await player.startLoop(GameSound.ambience, 0.6);
    expect(platform.count('resume'), 2);
    await player.dispose();
  });
}
