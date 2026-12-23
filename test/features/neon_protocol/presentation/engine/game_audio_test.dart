import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/fake_sound_player.dart';

final _here = Vector2(3.5, 3.5);

GameEvent _event(GameEventType type, {Vector2? at}) => GameEvent(
  type,
  at ?? _here,
  weapon: type == GameEventType.shotFired ? WeaponType.pulseBlaster : null,
);

void main() {
  late FakeSoundPlayer player;
  late GameAudio audio;
  late Duration time;

  setUp(() {
    time = Duration.zero;
    player = FakeSoundPlayer();
    audio = GameAudio(
      player: player,
      random: math.Random(7),
      now: () => time,
    )..volume = 0.8;
  });

  Future<void> unlock() async {
    audio.unlock();
    await pumpEventQueue();
  }

  void waitALittle() => time += const Duration(milliseconds: 100);

  double loudnessOf(GameEventType type, {double distance = 0}) {
    waitALittle();
    audio.onEvent(
      _event(type, at: _here + Vector2(distance, 0)),
      heardFrom: _here,
    );
    return player.played.last.volume;
  }

  group('sounds', () {
    test('every kind of event has one', () {
      for (final type in GameEventType.values) {
        expect(soundFor(_event(type)), isNotNull, reason: type.name);
      }
    });

    test('each weapon fires with its own', () {
      final shots = {
        for (final weapon in WeaponType.values)
          soundFor(GameEvent(GameEventType.shotFired, _here, weapon: weapon)),
      };
      expect(shots, {
        GameSound.pulseShot,
        GameSound.repeaterShot,
        GameSound.lanceShot,
      });
    });

    test('each has a file of its own on disk', () {
      final files = {for (final sound in GameSound.values) sound.file};
      expect(files, hasLength(GameSound.values.length));
      for (final file in files) {
        expect(
          File('assets/audio/neon_protocol/$file').existsSync(),
          isTrue,
          reason: file,
        );
      }
    });
  });

  group('loading', () {
    test('waits for unlock, then takes each sound once', () async {
      audio
        ..setPaused(paused: false)
        ..onEvent(_event(GameEventType.doorOpened));
      await pumpEventQueue();
      expect(player.loads, isEmpty);

      await unlock();
      await unlock();
      expect(player.loads, unorderedEquals(GameSound.values));
    });

    test('a later unlock retries only what failed', () async {
      player.missing.addAll([GameSound.door, GameSound.ambience]);
      await unlock();
      expect(player.loopVolume, isNull);
      player
        ..loads.clear()
        ..missing.clear();
      await unlock();
      expect(player.loads, [GameSound.door, GameSound.ambience]);
      expect(player.loopVolume, 0.8);
      audio.onEvent(_event(GameEventType.doorOpened));
      expect(player.playedSounds, [GameSound.door]);
    });

    test('a sound asked for too early is skipped, not queued', () async {
      player.download = Completer();
      await unlock();
      audio.onEvent(_event(GameEventType.doorOpened));
      player.download!.complete();
      await pumpEventQueue();
      expect(player.played, isEmpty);

      audio.onEvent(_event(GameEventType.doorOpened));
      expect(player.playedSounds, [GameSound.door]);
    });
  });

  group('effects', () {
    test('follow the volume, and stay silent at 0', () async {
      await unlock();
      expect(loudnessOf(GameEventType.doorOpened), 0.8);
      audio.volume = 0.4;
      expect(loudnessOf(GameEventType.doorOpened), 0.4);

      player.played.clear();
      audio.volume = 0;
      waitALittle();
      GameEventType.values.map(_event).forEach(audio.onEvent);
      expect(player.played, isEmpty);
    });

    test('repeat after 40 ms at the soonest, each on its own', () async {
      await unlock();
      void openDoor() => audio.onEvent(_event(GameEventType.doorOpened));
      openDoor();
      time += const Duration(milliseconds: 39);
      openDoor();
      audio.onEvent(_event(GameEventType.chargerUsed));
      time += const Duration(milliseconds: 1);
      openDoor();
      expect(player.playedSounds, [
        GameSound.door,
        GameSound.charger,
        GameSound.door,
      ]);
    });

    test('fade with distance', () async {
      await unlock();
      const type = GameEventType.enemyAlerted;
      final near = loudnessOf(type);
      final far = loudnessOf(type, distance: 6);
      final farther = loudnessOf(type, distance: 18);
      expect(near, 0.8);
      expect(far, closeTo(near / 2, 1e-9));
      expect(farther, inExclusiveRange(0.05, far));
    });

    test('automatic fire varies, and never exceeds the volume', () async {
      await unlock();
      final shots = [
        for (var i = 0; i < 20; i++) loudnessOf(GameEventType.shotFired),
      ];
      expect(shots.toSet().length, greaterThan(10));
      expect(shots, everyElement(inInclusiveRange(0.8 * 0.7, 0.8)));
    });

    test('the end of a level is heard while the game stands still', () async {
      await unlock();
      audio
        ..setPaused(paused: true)
        ..onEvent(_event(GameEventType.playerHurt))
        ..play(GameSound.gameOver);
      expect(player.playedSounds, [GameSound.playerHurt, GameSound.gameOver]);
    });
  });

  group('ambience', () {
    test('plays while the game does', () async {
      expect(player.loopVolume, isNull);
      await unlock();
      expect(player.loopVolume, 0.8);
      audio.setPaused(paused: true);
      expect(player.loopVolume, isNull);
      audio.setPaused(paused: false);
      expect(player.loopVolume, 0.8);
    });

    test('follows the volume live, also from 0', () async {
      audio.volume = 0;
      await unlock();
      expect(player.loopVolume, isNull);
      audio.volume = 0.3;
      expect(player.loopVolume, 0.3);
      audio.volume = 0.9;
      expect(player.loopVolume, 0.9);
      audio.volume = 0;
      expect(player.loopVolume, isNull);
    });

    test('stays quiet when the volume moves during a pause', () async {
      await unlock();
      audio
        ..setPaused(paused: true)
        ..volume = 0.5;
      expect(player.loopVolume, isNull);
      audio.setPaused(paused: false);
      expect(player.loopVolume, 0.5);
    });

    test('stays quiet when loaded during a pause', () async {
      player.download = Completer();
      await unlock();
      audio.setPaused(paused: true);
      player.download!.complete();
      await pumpEventQueue();
      expect(player.loopVolume, isNull);
    });
  });

  test('once disposed, nothing sounds any more', () async {
    player.download = Completer();
    await unlock();
    await audio.dispose();
    expect(player.disposals, 1);
    player.download!.complete();
    await pumpEventQueue();
    audio
      ..setPaused(paused: true)
      ..setPaused(paused: false)
      ..unlock()
      ..onEvent(_event(GameEventType.doorOpened));
    expect(player.loopVolume, isNull);
    expect(player.played, isEmpty);
    expect(player.loads, hasLength(GameSound.values.length));
  });

  for (final failsAtOnce in [true, false]) {
    final manner = failsAtOnce ? 'at once' : 'later';
    for (final broken in [
      BrokenSoundPlayer(failsAtOnce: failsAtOnce),
      RefusingSoundPlayer(failsAtOnce: failsAtOnce),
    ]) {
      test('a ${broken.runtimeType} failing $manner does no harm', () async {
        final audio = GameAudio(player: broken, now: () => time)
          ..volume = 0.5
          ..unlock();
        await pumpEventQueue();
        for (final type in GameEventType.values) {
          audio.onEvent(_event(type));
        }
        audio
          ..setPaused(paused: true)
          ..setPaused(paused: false);
        await pumpEventQueue();
        await expectLater(audio.dispose(), completes);
        expect(broken.calls, greaterThan(0));
      });
    }
  }
}
