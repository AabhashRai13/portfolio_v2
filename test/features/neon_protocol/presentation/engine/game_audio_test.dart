import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_audio.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/audio/game_sound.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/fake_sound_player.dart';

final _here = Vector2(3.5, 3.5);

GameEvent _event(GameEventType type, {Vector2? at, HunterProfile? hunter}) =>
    GameEvent(type, at ?? _here, hunter: hunter);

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

  double loudnessOf(
    GameEventType type, {
    double distance = 0,
    HunterProfile? hunter,
  }) {
    waitALittle();
    audio.onEvent(
      _event(type, at: _here + Vector2(distance, 0), hunter: hunter),
      heardFrom: _here,
    );
    return player.played.last.volume;
  }

  PlayedSound heardAt(
    double bearing, {
    double distance = 3,
    GameEventType type = GameEventType.doorOpened,
  }) {
    waitALittle();
    audio.onEvent(
      _event(type, at: _here + Vector2(distance, 0)),
      heardFrom: _here,
      bearing: bearing,
    );
    return player.played.last;
  }

  group('sounds', () {
    test('every event has one, but for those that are only seen', () {
      const silent = {
        GameEventType.caught,
        GameEventType.exitOpened,
        GameEventType.heardSomething,
        GameEventType.sawSomething,
        GameEventType.lostSight,
        GameEventType.checksHidingPlace,
        GameEventType.gaveUp,
        GameEventType.foundNothing,
        GameEventType.cameRound,
      };
      for (final type in GameEventType.values) {
        expect(
          soundFor(_event(type)),
          silent.contains(type) ? isNull : isNotNull,
          reason: type.name,
        );
      }
    });

    test('only the rivals shout as they give chase', () {
      for (final hunter in HunterProfile.values) {
        expect(
          soundFor(_event(GameEventType.chaseBegan, hunter: hunter)),
          hunter.isStaff ? isNull : GameSound.shout,
          reason: hunter.fullName,
        );
      }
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
      audio.onEvent(_event(GameEventType.ballTaken));
      time += const Duration(milliseconds: 1);
      openDoor();
      expect(player.playedSounds, [
        GameSound.door,
        GameSound.ballTaken,
        GameSound.door,
      ]);
    });

    test('fade with distance', () async {
      await unlock();
      const type = GameEventType.whistleBlown;
      final near = loudnessOf(type);
      final far = loudnessOf(type, distance: 6);
      final farther = loudnessOf(type, distance: 18);
      expect(near, 0.8);
      expect(far, closeTo(near / 2, 1e-9));
      expect(farther, inExclusiveRange(0.05, far));
    });

    test('footsteps vary, and never exceed the volume', () async {
      await unlock();
      for (final hunter in HunterProfile.values) {
        final steps = [
          for (var i = 0; i < 20; i++)
            loudnessOf(GameEventType.footstep, hunter: hunter),
        ];
        expect(steps.toSet().length, greaterThan(10), reason: hunter.fullName);
        expect(steps, everyElement(inInclusiveRange(0.8 * 0.7, 0.8)));
      }
    });

    test('a sound to the right is heard on the right', () async {
      await unlock();
      expect(heardAt(math.pi / 2).balance, closeTo(0.8, 1e-9));
      expect(heardAt(-math.pi / 2).balance, closeTo(-0.8, 1e-9));
      expect(heardAt(0).balance, closeTo(0, 1e-9));
      expect(heardAt(math.pi).balance, closeTo(0, 1e-9));
    });

    test('a sound where the listener stands is in the middle', () async {
      await unlock();
      expect(heardAt(math.pi / 2, distance: 0).balance, 0);
      expect(heardAt(math.pi / 2, distance: 1).balance, closeTo(0.8, 1e-9));
    });

    test('a sound half a cell to the right is half as far to the '
        'right', () async {
      await unlock();
      expect(heardAt(math.pi / 2, distance: 0.5).balance, closeTo(0.4, 1e-9));
    });

    test('a cue is in the middle, wherever it comes from', () async {
      await unlock();
      final cue = heardAt(math.pi / 2, type: GameEventType.chased);
      expect(cue.balance, 0);
    });

    test(
      'the Head and Moose step low, and the others each at a pitch of his own',
      () async {
        await unlock();
        const footsteps = {
          HunterProfile.grimsby: GameSound.footstepLow,
          HunterProfile.moose: GameSound.footstepLow,
          HunterProfile.stroud: GameSound.footstep,
          HunterProfile.stub: GameSound.footstepStub,
          HunterProfile.slink: GameSound.footstepSlink,
        };
        for (final hunter in HunterProfile.values) {
          waitALittle();
          audio.onEvent(_event(GameEventType.footstep, hunter: hunter));
          expect(player.playedSounds.last, footsteps[hunter]);
        }
      },
    );

    test('the player’s own step is quieter and in the middle', () async {
      await unlock();
      final step = heardAt(math.pi / 2, type: GameEventType.ownFootstep);
      expect(step.sound, GameSound.footstep);
      expect(step.volume, inInclusiveRange(0.4 * 0.75, 0.4));
      expect(step.balance, 0);
    });

    test('nobody’s step drowns out another’s at the same moment', () async {
      await unlock();
      void allStep() {
        audio.onEvent(_event(GameEventType.ownFootstep));
        for (final hunter in [HunterProfile.stroud, HunterProfile.slink]) {
          audio.onEvent(_event(GameEventType.footstep, hunter: hunter));
        }
      }

      allStep();
      allStep();
      expect(player.playedSounds, [
        GameSound.footstep,
        GameSound.footstep,
        GameSound.footstepSlink,
      ]);
    });

    test('being noticed, chased and in the clear each have a sound', () async {
      await unlock();
      [
        GameEventType.noticed,
        GameEventType.chased,
        GameEventType.allClear,
      ].map(_event).forEach(audio.onEvent);
      expect(player.playedSounds, [
        GameSound.noticed,
        GameSound.chased,
        GameSound.allClear,
      ]);
    });

    test('a cue is as loud far off as close by', () async {
      await unlock();
      expect(loudnessOf(GameEventType.noticed, distance: 40), 0.8);
    });

    test('a cue does not repeat within two seconds', () async {
      await unlock();
      void notice() => audio.onEvent(_event(GameEventType.noticed));
      notice();
      time += const Duration(seconds: 1);
      notice();
      expect(player.playedSounds, [GameSound.noticed]);

      time += const Duration(seconds: 2);
      notice();
      expect(player.playedSounds, [GameSound.noticed, GameSound.noticed]);
    });

    test('the end of a level is heard while the game stands still', () async {
      await unlock();
      audio
        ..setPaused(paused: true)
        ..onEvent(_event(GameEventType.whistleBlown))
        ..play(GameSound.caught);
      expect(player.playedSounds, [GameSound.whistle, GameSound.caught]);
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
